#if CAPSTONE_HAS_AARCH64
import Foundation
import Capstone

/// capstone's decoding of one sample compared with otool's, word by word.
struct OtoolAgreementComparison: Sendable {
    /// A word the two decode differently after every rule has been applied.
    struct Difference: Sendable, CustomStringConvertible {
        let address: UInt64
        let word: UInt32
        let otool: String
        let capstone: String

        var description: String {
            "0x\(String(address, radix: 16)) \(OtoolListing.hex(word)): otool `\(otool)`, capstone `\(capstone)`"
        }
    }

    let sample: OtoolAgreementSample
    /// Words both decoded and compared.
    private(set) var comparedCount = 0
    /// Words whose texts agree once the rules are applied.
    private(set) var agreedCount = 0
    /// How many words each rule changed, on either side.
    private(set) var ruleCounts: [OtoolListing.Rule: Int] = [:]
    /// Differences a named category explains, by category.
    private(set) var explainedDifferences: [OtoolListing.DifferenceCategory: [Difference]] = [:]
    /// Differences no category explains: what `decodesEverySampleLikeOtool` fails on.
    private(set) var unexplainedDifferences: [Difference] = []

    /// Address operands compared.
    private(set) var addressComparedCount = 0
    /// Address operands compared, by kind: branch, adrp, adr, literal load.
    private(set) var addressComparedCountByKind: [String: Int] = [:]
    /// Address operands that differ: what `addressOperandsAgreeEverywhere` fails on.
    private(set) var addressDifferences: [Difference] = []
    /// Address operands otool printed in a form no address can be read from, by reason.
    private(set) var addressesNotComparable: [String: Int] = [:]
    /// Words otool decodes and capstone decodes too but marks illegal
    /// (`isIllegal`). The text comparison does not see them — capstone still prints
    /// the instruction — but MachODisassembly prints such a word as `.long`.
    private(set) var illegalWhereOtoolDecodes: [Difference] = []

    /// Address operands left out of the comparison, every reason together.
    var addressNotComparableCount: Int {
        addressesNotComparable.values.reduce(0, +)
    }

    init(sample: OtoolAgreementSample) throws {
        self.sample = sample
        let listing = try OtoolListing.load(path: sample.path, architecture: sample.architecture)
        let symbols = try SymbolAddresses.load(path: sample.path, architecture: sample.architecture)
        // The engine MachODisassembly decodes with: Apple's proprietary instructions,
        // and words that do not decode skipped as data rather than stopping the pass.
        let disassembler = try Disassembler<AArch64>(mode: .appleProprietary, skipData: SkipData())

        // Runs of consecutive words; otool prints `__text` without gaps, but a run
        // boundary costs nothing if it ever does not.
        var runStart = 0
        while runStart < listing.lines.count {
            var runEnd = runStart + 1
            while runEnd < listing.lines.count,
                  listing.lines[runEnd].address == listing.lines[runEnd - 1].address + 4 {
                runEnd += 1
            }
            compareRun(listing.lines[runStart ..< runEnd], symbols: symbols, disassembler: disassembler)
            runStart = runEnd
        }
    }

    private mutating func compareRun(
        _ lines: ArraySlice<OtoolListing.Line>,
        symbols: SymbolAddresses,
        disassembler: borrowing Disassembler<AArch64>
    ) {
        var bytes: [UInt8] = []
        bytes.reserveCapacity(lines.count * 4)
        for line in lines {
            withUnsafeBytes(of: line.word.littleEndian) { bytes.append(contentsOf: $0) }
        }
        let firstAddress = lines[lines.startIndex].address
        var offset = 0
        while offset < bytes.count {
            let slice = bytes[offset...]
            let consumed = disassembler.forEachInstruction(in: slice.span.bytes, address: firstAddress + UInt64(offset)) { instruction in
                let index = lines.startIndex + Int(instruction.address - firstAddress) / 4
                if instruction.isData {
                    recordUndecoded(lines[index])
                } else {
                    compare(lines[index], with: CapstoneEntry(instruction), symbols: symbols)
                }
            }
            offset += consumed
            if offset < bytes.count {
                // Skipping data, capstone goes on past what it does not decode; should
                // it ever stop, the word it stopped at is recorded and the pass goes on.
                recordUndecoded(lines[lines.startIndex + offset / 4])
                offset += 4
            }
        }
    }

    /// A word capstone does not decode.
    private mutating func recordUndecoded(_ line: OtoolListing.Line) {
        if !line.isDecoded {
            record(.bothCouldNotDecode, line: line, otool: line.text, capstone: "")
        } else {
            record(.capstoneCouldNotDecode, line: line, otool: line.text, capstone: "")
        }
    }

    /// What the comparison reads off a capstone instruction, copied out of the view.
    struct CapstoneEntry {
        let mnemonic: String
        let operandsText: String
        /// The address capstone computed, for the instructions that carry one: a
        /// literal load's is a memory operand with no base register whose
        /// displacement is the address (`ldr q1, 0x2bc0`); every other one's is the
        /// last immediate operand.
        let address: UInt64?
        /// Whether capstone decodes the word to an instruction the architecture forbids.
        let isIllegal: Bool

        init(_ instruction: borrowing InstructionView<AArch64>) {
            mnemonic = instruction.mnemonic
            operandsText = instruction.operandsText
            isIllegal = instruction.isIllegal
            let operands = instruction.operands
            if let literal = operands.last?.memory, literal.base == .invalid, literal.index == nil {
                address = UInt64(bitPattern: literal.displacement)
            } else {
                address = operands.last(where: { $0.immediateValue != nil })?.immediateValue.map { UInt64(bitPattern: $0) }
            }
        }

        var text: String {
            operandsText.isEmpty ? mnemonic : "\(mnemonic) \(operandsText)"
        }
    }

    private mutating func compare(_ line: OtoolListing.Line, with capstone: CapstoneEntry, symbols: SymbolAddresses) {
        guard line.isDecoded else {
            record(.otoolCouldNotDecode, line: line, otool: line.text, capstone: capstone.text)
            return
        }
        comparedCount += 1
        if capstone.isIllegal {
            illegalWhereOtoolDecodes.append(Difference(address: line.address, word: line.word, otool: line.text, capstone: capstone.text))
        }

        let capstoneTarget = capstone.address
        let otoolForm = OtoolListing.canonicalOtoolForm(of: line, symbols: symbols, capstoneTarget: capstoneTarget)
        let capstoneForm = OtoolListing.canonicalCapstoneForm(
            mnemonic: capstone.mnemonic,
            operands: capstone.operandsText,
            otoolUsesGenericVectorSyntax: OtoolListing.usesGenericVectorSyntax(line.operands)
        )
        for rule in otoolForm.rules.union(capstoneForm.rules) {
            ruleCounts[rule, default: 0] += 1
        }
        if otoolForm.text == capstoneForm.text {
            agreedCount += 1
        } else if let category = OtoolListing.DifferenceCategory.classify(otool: otoolForm, capstone: capstoneForm) {
            record(category, line: line, otool: line.text, capstone: capstone.text)
        } else {
            unexplainedDifferences.append(Difference(address: line.address, word: line.word, otool: line.text, capstone: capstone.text))
        }

        compareAddress(line, capstoneTarget: capstoneTarget, capstoneText: capstone.text, symbols: symbols)
    }

    private mutating func compareAddress(_ line: OtoolListing.Line, capstoneTarget: UInt64?, capstoneText: String, symbols: SymbolAddresses) {
        let otoolAddresses: Set<UInt64>
        switch OtoolListing.addressOperand(of: line, symbols: symbols) {
        case .none:
            return
        case .notComparable(let reason):
            addressesNotComparable[reason, default: 0] += 1
            return
        case .addresses(let addresses):
            otoolAddresses = addresses
        }
        addressComparedCount += 1
        addressComparedCountByKind[OtoolListing.addressKind(of: line.mnemonic), default: 0] += 1
        if let capstoneTarget, otoolAddresses.contains(capstoneTarget) {
            return
        }
        addressDifferences.append(Difference(
            address: line.address,
            word: line.word,
            otool: "\(line.text) => \(otoolAddresses.sorted().map(OtoolListing.addressText).joined(separator: " or "))",
            capstone: "\(capstoneText) => \(capstoneTarget.map(OtoolListing.addressText) ?? "no immediate")"
        ))
    }

    private mutating func record(_ category: OtoolListing.DifferenceCategory, line: OtoolListing.Line, otool: String, capstone: String) {
        explainedDifferences[category, default: []].append(Difference(address: line.address, word: line.word, otool: otool, capstone: capstone))
    }
}

extension OtoolAgreementComparison {
    /// The report: counts, then examples of each category and of what nothing explains.
    var report: String {
        var text = "# \(sample.testDescription)\n"
        text += "compared \(comparedCount), agreed \(agreedCount)\n"
        text += "address operands compared \(addressComparedCount), differing \(addressDifferences.count)\n"
        for (kind, count) in addressComparedCountByKind.sorted(by: { $0.key < $1.key }) {
            text += "    \(kind): \(count)\n"
        }
        text += "address operands not comparable \(addressNotComparableCount)\n"
        for (reason, count) in addressesNotComparable.sorted(by: { $0.key < $1.key }) {
            text += "    \(reason): \(count)\n"
        }
        text += "decoded by otool, marked illegal by capstone \(illegalWhereOtoolDecodes.count)\n"
        for difference in illegalWhereOtoolDecodes.prefix(5) {
            text += "    \(difference)\n"
        }
        text += "\n## Rules applied\n"
        for rule in OtoolListing.Rule.allCases {
            text += "\(rule.rawValue): \(ruleCounts[rule, default: 0])\n"
        }
        text += "\n## Categories\n"
        for category in OtoolListing.DifferenceCategory.allCases {
            let differences = explainedDifferences[category, default: []]
            text += "\(category.rawValue): \(differences.count)\n"
            for difference in differences.prefix(5) {
                text += "    \(difference)\n"
            }
        }
        let mnemonicDiffers = unexplainedDifferences.filter {
            $0.otool.split(separator: " ").first != $0.capstone.split(separator: " ").first
        }.count
        text += "\n## Unexplained: \(unexplainedDifferences.count)"
        text += " (mnemonic differs \(mnemonicDiffers), operands differ \(unexplainedDifferences.count - mnemonicDiffers))\n"
        var byMnemonicPair: [String: [Difference]] = [:]
        for difference in unexplainedDifferences {
            let key = "\(difference.otool.split(separator: " ").first ?? "") / \(difference.capstone.split(separator: " ").first ?? "")"
            byMnemonicPair[key, default: []].append(difference)
        }
        for (pair, differences) in byMnemonicPair.sorted(by: { $0.value.count > $1.value.count }) {
            text += "\(pair): \(differences.count)\n"
            for difference in differences.prefix(4) {
                text += "    \(difference)\n"
            }
        }
        text += "\n## Address differences: \(addressDifferences.count)\n"
        for difference in addressDifferences.prefix(50) {
            text += "    \(difference)\n"
        }
        return text
    }

    /// Writes the report to standard error, and to the report directory when one is set.
    func writeReport() {
        let text = report
        fputs(text, stderr)
        if let directory = OtoolAgreementEnvironment.reportDirectory {
            let name = sample.testDescription.replacingOccurrences(of: " ", with: "-") + ".txt"
            try? FileManager.default.createDirectory(atPath: directory, withIntermediateDirectories: true)
            try? text.write(toFile: (directory as NSString).appendingPathComponent(name), atomically: true, encoding: .utf8)
        }
    }
}

// MARK: - Address operands

extension OtoolListing {
    /// The address operand of an instruction `addressOperandsAgreeEverywhere`
    /// compares.
    enum AddressOperand {
        /// Not one of the address-carrying instructions.
        case none
        /// One of them, printed in a form no address can be read from.
        case notComparable(String)
        /// The address, or for a symbolic target every address its name stands for.
        case addresses(Set<UInt64>)
    }

    /// What kind of address operand an instruction with `addressOperand` carries.
    static func addressKind(of mnemonic: String) -> String {
        if isBranch(mnemonic) { return "branch target" }
        if mnemonic == "adrp" || mnemonic == "adr" { return mnemonic }
        return "literal load"
    }

    /// The address otool's line computes: a branch's or call's target, the page
    /// `adrp` forms, the address `adr` forms, a literal load's address.
    static func addressOperand(of line: Line, symbols: SymbolAddresses) -> AddressOperand {
        let operands = splitOperands(line.operands)
        guard let last = operands.last else { return .none }
        if isBranch(line.mnemonic) {
            if last.hasPrefix("0x"), let address = UInt64(last.dropFirst(2), radix: 16) {
                return .addresses([address])
            }
            let candidates = symbols.addresses(ofSymbolicOperand: last)
            return candidates.isEmpty ? .notComparable("branch target named by a symbol nm does not list") : .addresses(candidates)
        }
        switch line.mnemonic {
        case "adrp":
            guard operands.count == 2, let pages = Int64(last) else { return .notComparable("adrp operand not a page count") }
            return .addresses([adrpPage(at: line.address, pages: pages)])
        case "adr":
            guard operands.count == 2, let offset = immediate(last) else { return .notComparable("adr operand not an offset") }
            return .addresses([UInt64(bitPattern: Int64(bitPattern: line.address) &+ offset)])
        default:
            break
        }
        if literalLoadMnemonics.contains(line.mnemonic), operands.count == 2, !last.hasPrefix("[") {
            return literalAddress(last, at: line.address)
        }
        return .none
    }

    /// A literal load's address, printed as the address (`0x2bc0`) or, by older
    /// otools, as an offset from the instruction (`#-0xf4`).
    private static func literalAddress(_ operand: String, at address: UInt64) -> AddressOperand {
        if operand.hasPrefix("0x"), let literal = UInt64(operand.dropFirst(2), radix: 16) {
            return .addresses([literal])
        }
        if let offset = immediate(operand) {
            return .addresses([UInt64(bitPattern: Int64(bitPattern: address) &+ offset)])
        }
        return .notComparable("literal load operand not an address")
    }
}
#endif
