import CapstoneEnumsGenerator
import Foundation
import Testing

/// The smallest capstone.h `generate()` needs: it reads `cs_arch` to emit the
/// architecture table. The architecture it declares must be the one whose header
/// the fixture supplies, since the generator requires a header for every
/// architecture capstone.h has.
private func writeMinimalCapstoneHeader(to includeDirectory: URL, declaring architecture: String = "ARM") throws {
    let header = """
    typedef enum cs_arch {
        CS_ARCH_\(architecture) = 0,
        CS_ARCH_MAX,
        CS_ARCH_ALL = 0xFFFF,
    } cs_arch;
    """
    try header.write(
        to: includeDirectory.appendingPathComponent("capstone.h"),
        atomically: true,
        encoding: .utf8
    )
}

/// The built `capstone-enums-generator`, which SwiftPM puts next to this test bundle.
private func generatorExecutable() -> URL {
    Bundle(for: TestBundleMarker.self).bundleURL
        .deletingLastPathComponent()
        .appendingPathComponent("capstone-enums-generator")
}

private final class TestBundleMarker {}

/// What the generator writes for an `arm.h` holding `header` alone.
private func generatedArmEnums(from header: String) throws -> String {
    let fileManager = FileManager.default
    let temporaryDirectory = fileManager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let includeDirectory = temporaryDirectory.appendingPathComponent("include", isDirectory: true)
    let outputDirectory = temporaryDirectory.appendingPathComponent("output", isDirectory: true)
    try fileManager.createDirectory(at: includeDirectory, withIntermediateDirectories: true)
    try fileManager.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
    try writeMinimalCapstoneHeader(to: includeDirectory)
    try header.write(to: includeDirectory.appendingPathComponent("arm.h"), atomically: true, encoding: .utf8)

    try CapstoneEnumsGenerator().generate(input: includeDirectory, output: outputDirectory)
    return try String(contentsOf: outputDirectory.appendingPathComponent("ArmEnums.swift"), encoding: .utf8)
}

@Suite struct CapstoneEnumsGeneratorTests {
    /// The command line is the generator's interface, so it is driven as a process.
    /// A mistyped option has to stop it before it writes anything: ignored, `--chek`
    /// regenerated the files that a `--check` was meant to compare.
    @Test func unknownArgumentStopsBeforeWriting() throws {
        let fileManager = FileManager.default
        let tempDir = fileManager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let includeDir = tempDir.appendingPathComponent("include", isDirectory: true)
        let outputDir = tempDir.appendingPathComponent("output", isDirectory: true)
        try fileManager.createDirectory(at: includeDir, withIntermediateDirectories: true)
        try writeMinimalCapstoneHeader(to: includeDir)
        try "typedef enum arm_test { ARM_TEST_INVALID = 0 } arm_test;"
            .write(to: includeDir.appendingPathComponent("arm.h"), atomically: true, encoding: .utf8)

        let generator = Process()
        generator.executableURL = generatorExecutable()
        generator.arguments = ["--include", includeDir.path, "--output", outputDir.path, "--chek"]
        generator.standardOutput = FileHandle.nullDevice
        generator.standardError = FileHandle.nullDevice
        try generator.run()
        generator.waitUntilExit()

        #expect(generator.terminationStatus != 0)
        #expect(!fileManager.fileExists(atPath: outputDir.appendingPathComponent("Architecture+Generated.swift").path))
    }

    @Test func generatesSwiftEnumFromHeader() throws {
        let fileManager = FileManager.default
        let tempDir = fileManager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let includeDir = tempDir.appendingPathComponent("include", isDirectory: true)
        let outputDir = tempDir.appendingPathComponent("output", isDirectory: true)
        try fileManager.createDirectory(at: includeDir, withIntermediateDirectories: true)
        try writeMinimalCapstoneHeader(to: includeDir)
        try fileManager.createDirectory(at: outputDir, withIntermediateDirectories: true)

        let header = """
        typedef enum arm_test {
            ARM_TEST_INVALID = 0,
            ARM_TEST_FOO = 1,
            ARM_TEST_BAR = 3,
            ARM_TEST_FOO_ALIAS = ARM_TEST_FOO
        } arm_test;
        """
        let headerURL = includeDir.appendingPathComponent("arm.h")
        try header.write(to: headerURL, atomically: true, encoding: .utf8)

        let generator = CapstoneEnumsGenerator()
        try generator.generate(input: includeDir, output: outputDir)

        let generated = outputDir.appendingPathComponent("ArmEnums.swift")
        let contents = try String(contentsOf: generated, encoding: .utf8)

        #expect(contents.contains("public enum ArmTest"))
        #expect(contents.contains("case foo = 1"))
        #expect(contents.contains("case bar = 3"))
        // ARM_TEST_FOO_ALIAS = ARM_TEST_FOO: an alias is a value of the enum, the
        // case it names, not a bare integer that compares with nothing.
        #expect(contents.contains("public static let fooAlias: ArmTest = .foo"))
    }

    /// `cs_detail.groups` is an array of `uint8_t` and one C enum numbers every
    /// group, so with 255 of them only the end marker, never stored, goes past it.
    @Test func groupEndMarkerPastTheStorageIsLeftOut() throws {
        let contents = try generatedArmEnums(from: """
        typedef enum arm_insn_group {
            ARM_GRP_INVALID = 0,
            ARM_GRP_JUMP = 1,
            ARM_GRP_LAST = 255,
            ARM_GRP_ENDING
        } arm_insn_group;
        """)

        #expect(contents.contains("public enum ArmGrp: UInt8"))
        #expect(contents.contains("case last = 255"))
        #expect(!contents.contains("ending"))
    }

    /// A group past the storage would be read back as another one, so nothing is
    /// generated until the storage is widened.
    @Test func groupPastTheStorageStopsTheGeneration() throws {
        #expect(throws: GenerationError.self) {
            try generatedArmEnums(from: """
            typedef enum arm_insn_group {
                ARM_GRP_INVALID = 0,
                ARM_FEATURE_LAST = 256,
                ARM_GRP_ENDING
            } arm_insn_group;
            """)
        }
    }

    @Test func detectsOptionSetStyleBitmasks() throws {
        let fileManager = FileManager.default
        let tempDir = fileManager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let includeDir = tempDir.appendingPathComponent("include", isDirectory: true)
        let outputDir = tempDir.appendingPathComponent("output", isDirectory: true)
        try fileManager.createDirectory(at: includeDir, withIntermediateDirectories: true)
        try writeMinimalCapstoneHeader(to: includeDir)
        try fileManager.createDirectory(at: outputDir, withIntermediateDirectories: true)

        let header = """
        typedef enum arm_flags {
            ARM_FLAGS_INVALID = 0,
            ARM_FLAGS_READ = 1,
            ARM_FLAGS_WRITE = 2,
            ARM_FLAGS_EXECUTE = 4
        } arm_flags;
        """
        let headerURL = includeDir.appendingPathComponent("arm.h")
        try header.write(to: headerURL, atomically: true, encoding: .utf8)

        let generator = CapstoneEnumsGenerator()
        try generator.generate(input: includeDir, output: outputDir)

        let generated = outputDir.appendingPathComponent("ArmEnums.swift")
        let contents = try String(contentsOf: generated, encoding: .utf8)

        #expect(contents.contains("public struct ArmFlags: OptionSet"))
        #expect(contents.contains("public static let read = ArmFlags(rawValue: 1)"))
        #expect(contents.contains("public static let execute = ArmFlags(rawValue: 4)"))
    }

    @Test func parsesMacroDefinedOptionSets() throws {
        let fileManager = FileManager.default
        let tempDir = fileManager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let includeDir = tempDir.appendingPathComponent("include", isDirectory: true)
        let outputDir = tempDir.appendingPathComponent("output", isDirectory: true)
        try fileManager.createDirectory(at: includeDir, withIntermediateDirectories: true)
        try writeMinimalCapstoneHeader(to: includeDir, declaring: "X86")
        try fileManager.createDirectory(at: outputDir, withIntermediateDirectories: true)

        let header = """
        #define X86_EFLAGS_MODIFY_CF (1ULL << 1)
        #define X86_EFLAGS_RESET_OF (1ULL << 21)
        #define X86_FPU_FLAGS_MODIFY_C0 (1ULL << 0)
        #define X86_FPU_FLAGS_TEST_C3 (1ULL << 19)
        """
        let headerURL = includeDir.appendingPathComponent("x86.h")
        try header.write(to: headerURL, atomically: true, encoding: .utf8)

        let generator = CapstoneEnumsGenerator()
        try generator.generate(input: includeDir, output: outputDir)

        let contents = try String(contentsOf: outputDir.appendingPathComponent("X86Enums.swift"), encoding: .utf8)
        #expect(contents.contains("public struct X86Eflags: OptionSet"))
        #expect(contents.contains("public static let modifyCf = X86Eflags(rawValue: 2)"))
        #expect(contents.contains("public static let resetOf = X86Eflags(rawValue: 2097152)"))
        #expect(contents.contains("public struct X86FpuFlags: OptionSet"))
        #expect(contents.contains("public static let modifyC0 = X86FpuFlags(rawValue: 1)"))
        #expect(contents.contains("public static let testC3 = X86FpuFlags(rawValue: 524288)"))
    }

    /// capstone spells some distinct constants alike but for their underscores:
    /// PowerPC's `PPC_INS_ALIAS_MR` and `PPC_INS_ALIAS_MR_`, the record form, and
    /// Xtensa's `XTENSA_INS_L32I` and `XTENSA_INS__L32I`. Dropping the underscores
    /// gave each pair one Swift name, and the enum stopped compiling as soon as its
    /// trait was enabled.
    @Test func constantsDifferingOnlyInUnderscoresGetDistinctNames() throws {
        let fileManager = FileManager.default
        let tempDir = fileManager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let includeDir = tempDir.appendingPathComponent("include", isDirectory: true)
        let outputDir = tempDir.appendingPathComponent("output", isDirectory: true)
        try fileManager.createDirectory(at: includeDir, withIntermediateDirectories: true)
        try writeMinimalCapstoneHeader(to: includeDir)
        try fileManager.createDirectory(at: outputDir, withIntermediateDirectories: true)

        let header = """
        typedef enum arm_insn {
            ARM_INS_INVALID = 0,
            ARM_INS_ALIAS_MR,
            ARM_INS_ALIAS_MR_,
            ARM_INS__ALIAS_MR,
            ARM_INS_ALIAS_MR_SAME = ARM_INS_ALIAS_MR_,
        } arm_insn;
        """
        try header.write(to: includeDir.appendingPathComponent("arm.h"), atomically: true, encoding: .utf8)

        try CapstoneEnumsGenerator().generate(input: includeDir, output: outputDir)

        let contents = try String(contentsOf: outputDir.appendingPathComponent("ArmEnums.swift"), encoding: .utf8)
        #expect(contents.contains("case aliasMr = 1"))
        #expect(contents.contains("case aliasMr_ = 2"))
        #expect(contents.contains("case _aliasMr = 3"))
        #expect(contents.contains("public static let aliasMrSame: ArmIns = .aliasMr_"))
    }

    /// libclang gives a comment to every constant after it, up to the next comment,
    /// because only commas separate them. A heading was repeated for its whole
    /// section, the markers around the parts of a header generated from LLVM
    /// documented thousands of constants, and in sh.h every comment sat on the
    /// constant after its own.
    @Test func commentDocumentsOnlyTheConstantNextToIt() throws {
        let fileManager = FileManager.default
        let tempDir = fileManager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let includeDir = tempDir.appendingPathComponent("include", isDirectory: true)
        let outputDir = tempDir.appendingPathComponent("output", isDirectory: true)
        try fileManager.createDirectory(at: includeDir, withIntermediateDirectories: true)
        try writeMinimalCapstoneHeader(to: includeDir)

        let header = """
        typedef enum arm_reg {
            // generated content <ArmGenCSRegEnum.inc> begin
            // clang-format off

            ARM_REG_INVALID = 0,
            ARM_REG_A = 1,
            ARM_REG_B = 2, ///< The second register.
            ARM_REG_C = 3,

            // Saved across calls.
            ARM_REG_D = 4,
            ARM_REG_E = 5, // Not a documentation comment.
            ARM_REG_F = 6,

            /// Documentation on
            /// two lines.
            ARM_REG_G = 7,

            // A note about the section, followed by a blank line.

            ARM_REG_H =
                8, ///< Lost: libclang does not look below the constant's first line.

            // clang-format off
            // Documentation below a marker.
            ARM_REG_I = 9,
            ARM_REG_J = 10,
            ARM_REG_K = 11, /// <= sh.h writes this for ///<; libclang gives it to the next constant.
            ARM_REG_L = 12,
            // clang-format on
            // generated content <ArmGenCSRegEnum.inc> end
            ARM_REG_ENDING,
        } arm_reg;
        """
        try header.write(to: includeDir.appendingPathComponent("arm.h"), atomically: true, encoding: .utf8)

        try CapstoneEnumsGenerator().generate(input: includeDir, output: outputDir)

        let contents = try String(contentsOf: outputDir.appendingPathComponent("ArmEnums.swift"), encoding: .utf8)
        #expect(contents.contains("""
        public enum ArmReg: UInt16, Sendable {
            case invalid = 0
            case a = 1
            /// The second register.
            case b = 2
            case c = 3
            /// Saved across calls.
            case d = 4
            /// Not a documentation comment.
            case e = 5
            case f = 6
            /// Documentation on two lines.
            case g = 7
            case h = 8
            /// Documentation below a marker.
            case i = 9
            case j = 10
            case k = 11
            case l = 12
            case ending = 13
        }
        """), "\(contents)")
    }

    /// Models an upstream header rename, as v6 did with arm64.h: the files were
    /// generated, then the header they came from disappeared. Skipping the
    /// architecture leaves those files alone, so `--check` would call them current.
    @Test func missingHeaderOfDeclaredArchitectureFailsTheCheck() throws {
        let fileManager = FileManager.default
        let tempDir = fileManager.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let includeDir = tempDir.appendingPathComponent("include", isDirectory: true)
        let outputDir = tempDir.appendingPathComponent("output", isDirectory: true)
        try fileManager.createDirectory(at: includeDir, withIntermediateDirectories: true)
        try writeMinimalCapstoneHeader(to: includeDir)
        try fileManager.createDirectory(at: outputDir, withIntermediateDirectories: true)

        let headerURL = includeDir.appendingPathComponent("arm.h")
        try "typedef enum arm_test { ARM_TEST_INVALID = 0 } arm_test;"
            .write(to: headerURL, atomically: true, encoding: .utf8)
        let generator = CapstoneEnumsGenerator()
        try generator.generate(input: includeDir, output: outputDir)
        try fileManager.removeItem(at: headerURL)

        let error = try #require(throws: GenerationError.self) {
            try generator.generate(input: includeDir, output: outputDir, checkOnly: true)
        }
        guard case .missingHeader("arm.h") = error else {
            Issue.record("expected missingHeader(\"arm.h\"), got \(error)")
            return
        }
    }
}
