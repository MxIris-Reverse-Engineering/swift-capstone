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
        let comparison = try await OtoolAgreementCache.shared.comparison(of: sample)
        comparison.writeReport()
        Attachment.record(comparison.report, named: "\(sample.testDescription).txt")
        let unexplained = comparison.unexplainedDifferences
        for difference in unexplained.prefix(40) {
            Issue.record("\(sample.testDescription): \(difference)")
        }
        #expect(unexplained.isEmpty, "\(unexplained.count) differences no named category explains")
        // Reported as a category, but a gap all the same: capstone's linear
        // disassembly stops at a word it cannot decode.
        let undecoded = comparison.explainedDifferences[.capstoneCouldNotDecode, default: []]
        for difference in undecoded.prefix(40) {
            Issue.record("\(sample.testDescription): capstone could not decode \(difference)")
        }
        #expect(undecoded.isEmpty, "\(undecoded.count) words otool decodes and capstone does not")
        #expect(comparison.comparedCount > 0)
    }

    @Test("branch targets, adrp / adr addresses and literal addresses agree everywhere", arguments: OtoolAgreementSample.all)
    func addressOperandsAgreeEverywhere(sample: OtoolAgreementSample) async throws {
        let comparison = try await OtoolAgreementCache.shared.comparison(of: sample)
        for difference in comparison.addressDifferences.prefix(40) {
            Issue.record("\(sample.testDescription): \(difference)")
        }
        #expect(comparison.addressDifferences.isEmpty, "\(comparison.addressDifferences.count) address operands differ")
        #expect(comparison.addressComparedCount > 0)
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
