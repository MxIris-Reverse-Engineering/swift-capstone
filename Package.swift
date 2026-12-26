// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription
import Foundation

func envEnable(_ key: String, default defaultValue: Bool = false) -> Bool {
    let value = Context.environment[key]
    guard let value else {
        return defaultValue
    }
    if value == "1" {
        return true
    } else if value == "0" {
        return false
    } else {
        return defaultValue
    }
}

let usingLocalDependencies = envEnable("USING_LOCAL_DEPENDENCIES")
let buildingDocumentation = envEnable("SWIFT_CAPSTONE_DOCUMENTATION")

extension Package.Dependency {
    enum LocalSearchPath {
        case package(path: String, isRelative: Bool, isEnabled: Bool = usingLocalDependencies, traits: Set<PackageDescription.Package.Dependency.Trait> = [.defaults])
    }

    static func package(local localSearchPaths: LocalSearchPath..., remote: Package.Dependency) -> Package.Dependency {
        let currentFilePath = #filePath
        let isClonedDependency = currentFilePath.contains("/checkouts/") ||
            currentFilePath.contains("/SourcePackages/") ||
            currentFilePath.contains("/.build/")

        if isClonedDependency {
            return remote
        }
        for local in localSearchPaths {
            switch local {
            case .package(let path, let isRelative, let isEnabled, let traits):
                guard isEnabled else { continue }
                let url = if isRelative {
                    URL(fileURLWithPath: path, relativeTo: URL(fileURLWithPath: #filePath))
                } else {
                    URL(fileURLWithPath: path)
                }

                if FileManager.default.fileExists(atPath: url.path) {
                    return .package(path: url.path, traits: traits)
                }
            }
        }
        return remote
    }
}

let architectures: [(trait: String, define: String)] = [
    ("ARM", "CAPSTONE_HAS_ARM"),
    // v6 renamed ARM64 to AArch64 and SYSZ to SYSTEMZ. The capstone package still
    // accepts the old ARM64 trait as an alias, but new code should use these.
    ("ARM64", "CAPSTONE_HAS_AARCH64"),
    ("AARCH64", "CAPSTONE_HAS_AARCH64"),
    ("MIPS", "CAPSTONE_HAS_MIPS"),
    ("X86", "CAPSTONE_HAS_X86"),
    ("POWERPC", "CAPSTONE_HAS_POWERPC"),
    ("SPARC", "CAPSTONE_HAS_SPARC"),
    ("SYSTEMZ", "CAPSTONE_HAS_SYSTEMZ"),
    ("XCORE", "CAPSTONE_HAS_XCORE"),
    ("M68K", "CAPSTONE_HAS_M68K"),
    ("TMS320C64X", "CAPSTONE_HAS_TMS320C64X"),
    ("M680X", "CAPSTONE_HAS_M680X"),
    ("EVM", "CAPSTONE_HAS_EVM"),
    ("MOS65XX", "CAPSTONE_HAS_MOS65XX"),
    ("WASM", "CAPSTONE_HAS_WASM"),
    ("BPF", "CAPSTONE_HAS_BPF"),
    ("RISCV", "CAPSTONE_HAS_RISCV"),
    ("SH", "CAPSTONE_HAS_SH"),
    ("TRICORE", "CAPSTONE_HAS_TRICORE"),
    // Added in v6.
    ("ALPHA", "CAPSTONE_HAS_ALPHA"),
    ("HPPA", "CAPSTONE_HAS_HPPA"),
    ("LOONGARCH", "CAPSTONE_HAS_LOONGARCH"),
    ("XTENSA", "CAPSTONE_HAS_XTENSA"),
    ("ARC", "CAPSTONE_HAS_ARC"),
]

// Conditionally forward each trait to capstone C dependency
let capstoneTraits: Set<Package.Dependency.Trait> = Set(
    architectures.map { .trait(name: $0.trait, condition: .when(traits: [$0.trait])) },
)

/// Architectures this package wraps: each has a `DisassemblyArchitecture` type.
///
/// Grows one entry at a time as each architecture is adapted. The others keep their
/// traits declared, and enabling one compiles it into capstone and builds its
/// generated enums, but there is no Swift type to decode it with.
///
/// See Documentations/Evolutions/0001-adapt-capstone-v6.md.
let adaptedArchitectures: Set<String> = [
    "AARCH64",
]

/// SwiftPM treats a package that declares no default traits as having none enabled.
/// Every architecture wrapper under Sources/Capstone sits behind `#if CAPSTONE_HAS_*`,
/// and the conditional forwarding above only fires for traits this package has enabled,
/// so without a default set the build produced a Capstone module containing no
/// architecture types at all and a capstone dependency with no architecture compiled in.
let defaultTrait = Trait.default(enabledTraits: adaptedArchitectures)

let package = Package(
    name: "swift-capstone",
    // RawSpan, which the decoding entry points take, needs macOS 10.14.4 or the
    // matching releases; these are the two downstream packages' minimums.
    platforms: [
        .macOS(.v10_15),
        .iOS(.v13),
        .tvOS(.v13),
        .watchOS(.v6),
        .visionOS(.v1),
    ],
    products: [
        .library(
            name: "Capstone",
            targets: ["Capstone"],
        ),
    ],
    traits: Set(architectures.map { Trait(name: $0.trait) } + [defaultTrait]),
    dependencies: [
        .package(
            local: .package(
                path: "../capstone",
                isRelative: true,
                traits: capstoneTraits,
            ),
            // Exactly the version the enums under Sources/Capstone were generated from.
            // capstone numbers instructions and registers in header order, and a patch
            // release that adds one moves every number after it: built with another
            // version, this package names the wrong instructions without any error.
            remote: .package(
                url: "https://github.com/MxIris-Reverse-Engineering/capstone",
                exact: "6.0.102",
                traits: capstoneTraits,
            ),
        ),
        .package(
            remote: .package(
                url: "https://github.com/MxIris-DeveloperTool/swift-clang",
                from: "0.2.0",
            ),
        ),

    ],
    targets: [
        .target(
            name: "Capstone",
            dependencies: [
                .product(name: "Ccapstone", package: "capstone"),
            ],
            cSettings: architectures.map {
                .define($0.define, .when(traits: [$0.trait]))
            },
            // Unsafe code is confined to where the module meets capstone's C API, and
            // marked there; anything unsafe elsewhere is a warning. Each file imports
            // what it uses: Ccapstone `internal`, so no C type can reach a public
            // signature, and Foundation wherever one of its members is called.
            swiftSettings: architectures.map {
                .define($0.define, .when(traits: [$0.trait]))
            } + [
                .strictMemorySafety(),
                .enableUpcomingFeature("MemberImportVisibility"),
            ],
        ),
        .plugin(
            name: "CapstoneEnumsGeneratePlugin",
            capability: .command(
                intent: .custom(verb: "generate-enums", description: ""),
                permissions: [
                    .writeToPackageDirectory(reason: "This plugin creates a enum file at the root of the package."),
                ],
            ),
            dependencies: [
                "capstone-enums-generator",
            ],
        ),
        .target(
            name: "CapstoneEnumsGenerator",
            dependencies: [
                .product(name: "Clang", package: "swift-clang"),
            ],
        ),
        .executableTarget(
            name: "capstone-enums-generator",
            dependencies: [
                "CapstoneEnumsGenerator",
            ],
        ),

        .testTarget(
            name: "CapstoneTests",
            dependencies: [
                "Capstone",
                // For the tests that hand the view a C struct no instruction decodes to.
                .product(name: "Ccapstone", package: "capstone"),
            ],
            swiftSettings: architectures.map {
                .define($0.define, .when(traits: [$0.trait]))
            },
        ),
        .testTarget(
            name: "CapstoneEnumsGeneratorTests",
            // The command-line tests run the built generator, so it has to be built
            // before they are.
            dependencies: ["CapstoneEnumsGenerator", "capstone-enums-generator"],
        ),
    ],
    // Swift 6, as both downstream packages use. The tests depend on it too: Swift 5
    // mode lets a non-Sendable type through a Sendable requirement without a word,
    // so SendableTests could never fail there.
    swiftLanguageModes: [.v6],
)

// swift-docc-plugin matters only to whoever builds the documentation. Left out of
// ordinary resolution, packages depending on this one never fetch it.
if buildingDocumentation {
    package.dependencies.append(
        .package(url: "https://github.com/swiftlang/swift-docc-plugin", from: "1.4.0"),
    )
}
