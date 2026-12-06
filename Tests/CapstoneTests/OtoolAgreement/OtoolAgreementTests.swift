#if CAPSTONE_HAS_AARCH64
import Foundation
import Testing
import Capstone

/// A slice of a binary on this Mac whose whole `__TEXT,__text` is compared.
struct OtoolAgreementSample: Sendable, CustomTestStringConvertible {
    let path: String
    let architecture: String

    var testDescription: String {
        "\((path as NSString).lastPathComponent) \(architecture)"
    }

    /// Why this Mac has no such sample — the file is not there (Xcode lives
    /// elsewhere), or has no such slice (no `arm64e.x1` before macOS 27) — or `nil`.
    var missingReason: String? {
        guard FileManager.default.fileExists(atPath: path) else {
            return "\(path) does not exist"
        }
        guard let output = try? ToolRunner.run(["lipo", "-archs", path]) else {
            return "lipo cannot read the architectures of \(path)"
        }
        let architectures = String(decoding: output, as: UTF8.self).split(whereSeparator: \.isWhitespace)
        guard architectures.contains(Substring(architecture)) else {
            return "\(path) has no \(architecture) slice, only \(architectures.joined(separator: " "))"
        }
        return nil
    }

    /// Skips the running test case when this Mac has no such sample: the samples
    /// are binaries of the Mac the suite runs on, not fixtures. The reason goes to
    /// standard error as well, since the console does not print a cancelled case's
    /// comment. `false` when the case should go on.
    func skipsWhenMissing() throws -> Bool {
        guard let reason = missingReason else { return false }
        let message = "skipped, \(testDescription) is not on this Mac: \(reason)"
        fputs(message + "\n", stderr)
        #if compiler(>=6.3)
        try Test.cancel(Comment(rawValue: message))
        #else
        return true
        #endif
    }

    static let all: [OtoolAgreementSample] = {
        let finder = "/System/Library/CoreServices/Finder.app/Contents/MacOS/Finder"
        let controlCenter = "/System/Library/CoreServices/ControlCenter.app/Contents/MacOS/ControlCenter"
        let calculator = "/System/Applications/Calculator.app/Contents/MacOS/Calculator"
        // The only sample with literal loads (`ldr q1, 0x2bc0`): the others have none.
        let dyld = "/usr/lib/dyld"
        let dvtFoundation = "/Applications/Xcode.app/Contents/SharedFrameworks/DVTFoundation.framework/Versions/A/DVTFoundation"
        return [
            OtoolAgreementSample(path: finder, architecture: "arm64e"),
            OtoolAgreementSample(path: finder, architecture: "arm64e.x1"),
            OtoolAgreementSample(path: controlCenter, architecture: "arm64e"),
            OtoolAgreementSample(path: controlCenter, architecture: "arm64e.x1"),
            OtoolAgreementSample(path: calculator, architecture: "arm64e"),
            OtoolAgreementSample(path: calculator, architecture: "arm64e.x1"),
            OtoolAgreementSample(path: dvtFoundation, architecture: "arm64"),
            OtoolAgreementSample(path: dyld, architecture: "arm64e"),
        ]
    }()
}

enum OtoolAgreementEnvironment {
    /// The comparison runs only when asked for and when `otool` is there to ask.
    static let isEnabled: Bool =
        ProcessInfo.processInfo.environment["CAPSTONE_OTOOL_AGREEMENT"] == "1"
        && ToolRunner.isAvailable("otool")
        && ToolRunner.isAvailable("nm")

    /// Where a full report per sample is written, when set.
    static let reportDirectory: String? = ProcessInfo.processInfo.environment["CAPSTONE_OTOOL_AGREEMENT_REPORT_DIRECTORY"]
}

/// capstone against `otool -tVj` over the whole `__TEXT,__text` of real binaries.
///
/// Opt-in: `CAPSTONE_OTOOL_AGREEMENT=1 swift test --filter OtoolAgreementTests`.
/// otool is the reference; see Documentations/Internal/OtoolAgreement.md for the
/// samples, the rules and the last run's numbers.
@Suite("Otool agreement", .enabled(if: OtoolAgreementEnvironment.isEnabled))
struct OtoolAgreementTests {
    @Test("capstone decodes every sample as otool does, up to named spelling differences", arguments: OtoolAgreementSample.all)
    func decodesEverySampleLikeOtool(sample: OtoolAgreementSample) async throws {
        guard try !sample.skipsWhenMissing() else { return }
        let comparison = try await OtoolAgreementCache.shared.comparison(of: sample)
        comparison.writeReport()
        Attachment.record(comparison.report, named: "\(sample.testDescription).txt")
        let unexplained = comparison.unexplainedDifferences
        for difference in unexplained.prefix(40) {
            Issue.record("\(sample.testDescription): \(difference)")
        }
        #expect(unexplained.isEmpty, "\(unexplained.count) differences no named category explains")
        // Reported as a category, but a gap all the same: the engine runs
        // with `skipData`, so a word capstone cannot decode is marked as data
        // and disassembly carries on past it, while otool decodes that word
        // as an instruction.
        let undecoded = comparison.explainedDifferences[.capstoneCouldNotDecode, default: []]
        for difference in undecoded.prefix(40) {
            Issue.record("\(sample.testDescription): capstone could not decode \(difference)")
        }
        #expect(undecoded.isEmpty, "\(undecoded.count) words otool decodes and capstone does not")
        // Compared as text like any other, but MachODisassembly prints a word capstone
        // marks illegal as `.long`: a real instruction would be lost from its listing.
        let illegal = comparison.illegalWhereOtoolDecodes
        for difference in illegal.prefix(40) {
            Issue.record("\(sample.testDescription): capstone marks illegal \(difference)")
        }
        #expect(illegal.isEmpty, "\(illegal.count) words otool decodes and capstone marks illegal")
        #expect(comparison.comparedCount > 0)
    }

    @Test("branch targets, adrp / adr addresses and literal addresses agree everywhere", arguments: OtoolAgreementSample.all)
    func addressOperandsAgreeEverywhere(sample: OtoolAgreementSample) async throws {
        guard try !sample.skipsWhenMissing() else { return }
        let comparison = try await OtoolAgreementCache.shared.comparison(of: sample)
        for difference in comparison.addressDifferences.prefix(40) {
            Issue.record("\(sample.testDescription): \(difference)")
        }
        #expect(comparison.addressDifferences.isEmpty, "\(comparison.addressDifferences.count) address operands differ")
        #expect(comparison.addressComparedCount > 0)
    }
}

/// A sample this Mac does not have is skipped, not failed: whether it is here is
/// read off the file and its slices.
@Suite(.enabled(if: ToolRunner.isAvailable("lipo"), "lipo reads a file's slices"))
struct OtoolAgreementSampleTests {
    @Test func aFileThatIsNotThereIsMissing() {
        let sample = OtoolAgreementSample(path: "/nonexistent/OtoolAgreementSample", architecture: "arm64")
        #expect(sample.missingReason?.contains("does not exist") == true)
    }

    @Test func aSliceTheFileDoesNotHaveIsMissing() {
        let sample = OtoolAgreementSample(path: "/usr/lib/dyld", architecture: "ppc")
        #expect(sample.missingReason?.contains("has no ppc slice") == true)
    }
}

/// One comparison per sample, shared by the two tests.
actor OtoolAgreementCache {
    static let shared = OtoolAgreementCache()

    private var comparisons: [String: Task<OtoolAgreementComparison, any Error>] = [:]

    func comparison(of sample: OtoolAgreementSample) async throws -> OtoolAgreementComparison {
        let key = sample.testDescription
        if let existing = comparisons[key] {
            return try await existing.value
        }
        // A detached task: the comparison runs otool and decodes millions of words,
        // and must not hold the actor while it does.
        let task = Task.detached { try OtoolAgreementComparison(sample: sample) }
        comparisons[key] = task
        return try await task.value
    }
}
#endif
