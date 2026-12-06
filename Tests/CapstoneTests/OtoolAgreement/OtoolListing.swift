#if CAPSTONE_HAS_AARCH64
import Foundation

/// The `__TEXT,__text` section of one Mach-O slice as `otool -tVj` prints it, and
/// the rules that bring otool's spelling and capstone's to one form.
///
/// otool (llvm-otool, the LLVM disassembler) is the reference the agreement tests
/// compare capstone with. Every difference between the two that is a matter of
/// spelling, not of decoding, is removed by a named `Rule`; what survives the rules
/// either falls under a named `DifferenceCategory` or fails the test. See
/// Documentations/Internal/OtoolAgreement.md.
struct OtoolListing: Sendable {
    /// One instruction line: `<address>\t<word>\t<mnemonic>\t<operands> ; <comment>`.
    struct Line: Sendable {
        let address: UInt64
        let word: UInt32
        /// Empty when otool did not decode the word: it prints `.long 0x…` then.
        let mnemonic: String
        /// The operands without otool's comment (rule `commentRemoved`).
        let operands: String
        /// What otool printed after ` ; `, or `nil`.
        let comment: String?

        var isDecoded: Bool {
            !mnemonic.isEmpty
        }

        /// The line as otool printed it, without the comment.
        var text: String {
            guard isDecoded else { return ".long 0x\(OtoolListing.hex(word))" }
            return operands.isEmpty ? mnemonic : "\(mnemonic) \(operands)"
        }
    }

    let lines: [Line]

    /// Runs `xcrun otool -arch <architecture> -tVj <path>`.
    ///
    /// `-j` prints each instruction's word, so the raw bytes and the reference
    /// disassembly come from one run and cannot be misaligned. This otool prints
    /// the same text for `-tv` and `-tV`: both name a branch target that has a
    /// symbol, which `SymbolAddresses` undoes.
    static func load(path: String, architecture: String) throws -> OtoolListing {
        let output = try ToolRunner.run(["otool", "-arch", architecture, "-tVj", path])
        var lines: [Line] = []
        lines.reserveCapacity(output.count / 40)
        var sawSectionHeader = false
        let sectionHeader = Array("(__TEXT,__text)".utf8)
        for rawLine in output.split(separator: UInt8(ascii: "\n"), omittingEmptySubsequences: true) {
            guard sawSectionHeader else {
                sawSectionHeader = rawLine.starts(with: sectionHeader)
                continue
            }
            if let line = parse(rawLine) {
                lines.append(line)
            }
        }
        return OtoolListing(lines: lines)
    }

    /// Parses one line; `nil` for function labels (`name:`) and anything else that
    /// is not an instruction line.
    private static func parse(_ rawLine: ArraySlice<UInt8>) -> Line? {
        let fields = rawLine.split(separator: UInt8(ascii: "\t"), maxSplits: 3, omittingEmptySubsequences: false)
        guard fields.count >= 2,
              fields[0].count == 16,
              let address = UInt64(String(bytes: fields[0], encoding: .utf8) ?? "", radix: 16),
              fields[1].count == 8,
              let word = UInt32(String(bytes: fields[1], encoding: .utf8) ?? "", radix: 16)
        else {
            return nil
        }
        var mnemonic = fields.count > 2 ? String(bytes: fields[2], encoding: .utf8) ?? "" : ""
        var operands = fields.count > 3 ? String(bytes: fields[3], encoding: .utf8) ?? "" : ""
        var comment: String?
        if let separator = operands.range(of: " ; ") {
            comment = String(operands[separator.upperBound...])
            operands = String(operands[..<separator.lowerBound])
        } else if operands.hasPrefix("; ") {
            comment = String(operands.dropFirst(2))
            operands = ""
        }
        if mnemonic == ".long" {
            mnemonic = ""
            operands = ""
        }
        return Line(address: address, word: word, mnemonic: mnemonic, operands: operands, comment: comment)
    }

    static func hex(_ word: UInt32) -> String {
        let digits = String(word, radix: 16)
        return String(repeating: "0", count: 8 - digits.count) + digits
    }

    static func addressText(_ address: UInt64) -> String {
        "0x" + String(address, radix: 16)
    }
}

// MARK: - Rules

extension OtoolListing {
    /// The spelling rules. Each removes one way otool and capstone write the same
    /// instruction differently; the report counts how many words each one changed.
    enum Rule: String, CaseIterable, Sendable {
        /// otool's ` ; …` comment (symbol stubs, literal pools, the adrp page) is
        /// not part of the instruction.
        case commentRemoved
        /// otool prints a branch target that has a symbol as the symbol's name
        /// (`bl _objc_msgSend$copy`, `b "_foo:"`); the name is replaced by the
        /// address `nm` lists for it. A name several symbols carry, as local
        /// symbols of different files can, stands for all their addresses, and
        /// capstone's target counts as agreeing when it is one of them.
        case symbolicTargetResolved
        /// otool prints `adrp`'s immediate as a page count (`adrp x0, 328`),
        /// capstone as the page address; the count is turned into the address.
        case adrpPageCountToAddress
        /// otool prints `adr`'s immediate as an offset from the instruction
        /// (`adr x10, #16`), capstone as the address; the offset is turned into
        /// the address.
        case adrOffsetToAddress
        /// capstone prints the address 0 as `0` where it prints every other
        /// address in hexadecimal (`adrp x0, 0` in a dylib whose header is at 0).
        case zeroAddress
        /// otool uses Apple's vector syntax, the arrangement on the mnemonic
        /// (`mov.16b v0, v1`, `mov.s v0[1], w8`); capstone LLVM's generic one, on
        /// each register (`mov v0.16b, v1.16b`). capstone's text is rewritten into
        /// Apple's: the first arrangement goes onto the mnemonic and every register
        /// loses its own. Not applied where otool itself prints the generic form
        /// (`fcvtn v1.2s, v0.2d`), nor onto the mnemonic of an element copied into a
        /// scalar register (`mov d9, v0[1]`), which Apple's syntax leaves bare;
        /// other instructions with a scalar destination keep it (`uminv.4h h0, v0`,
        /// `fmul.d d0, d0, v2[1]`).
        case appleVectorSyntax
        /// otool prints every `#` immediate in hexadecimal except a bitfield's
        /// position and width; capstone prints those up to 9 in decimal and the rest
        /// in hexadecimal. Both sides' `#` integer immediates are rewritten in
        /// decimal.
        case immediateRadix
        /// otool prints a system register it has no name for in capitals
        /// (`S3_6_C15_C1_5`), capstone in lower case; `mrs` and `msr` operands are
        /// compared in lower case.
        case systemRegisterCase
    }

    /// Why a difference that survives the rules is not a spelling difference the
    /// rules could remove. Each is reported with its count; only a difference that
    /// falls under none fails `decodesEverySampleLikeOtool`.
    enum DifferenceCategory: String, CaseIterable, Sendable {
        /// otool printed `.long` for a word capstone decoded.
        case otoolCouldNotDecode
        /// capstone did not decode a word otool decoded.
        case capstoneCouldNotDecode
        /// Neither decoded the word: data in `__text`, such as a jump table.
        case bothCouldNotDecode
        /// capstone's error, not a spelling: the FEAT_PAuth_LR instructions
        /// `autiasppc`, `autibsppc`, `retaasppc` and `retabsppc` take a label, the
        /// address of the matching `pac…sppc` as a negative offset, and capstone
        /// prints it as `#0` (otool: `autibsppc #-0x54`). capstone's
        /// `DecodePCRelLabel16` never adds the operand. Not an address operand
        /// `addressOperandsAgreeEverywhere` covers.
        case pointerAuthenticationLabelDropped
        /// otool names a system register capstone knows only by its encoding
        /// (`mrs x9, TINDEX_EL0` against `mrs x9, s3_3_c4_c0_3`). capstone's
        /// generic name is read straight off the word, so it names the same register.
        case systemRegisterNamedOnlyByOtool

        static let pointerAuthenticationLabelMnemonics: Set<String> = ["autiasppc", "autibsppc", "retaasppc", "retabsppc"]

        /// The category a difference that survived the rules falls under, or `nil`
        /// when none does.
        static func classify(otool: CanonicalForm, capstone: CanonicalForm) -> DifferenceCategory? {
            if otool.mnemonic == capstone.mnemonic,
               pointerAuthenticationLabelMnemonics.contains(otool.mnemonic),
               capstone.operands == "#0" {
                return .pointerAuthenticationLabelDropped
            }
            if otool.mnemonic == capstone.mnemonic, otool.mnemonic == "mrs" || otool.mnemonic == "msr" {
                let otoolOperands = OtoolListing.splitOperands(otool.operands)
                let capstoneOperands = OtoolListing.splitOperands(capstone.operands)
                let registerIndex = otool.mnemonic == "mrs" ? 1 : 0
                if otoolOperands.count == 2, capstoneOperands.count == 2,
                   otoolOperands[1 - registerIndex] == capstoneOperands[1 - registerIndex],
                   OtoolListing.isGenericSystemRegister(capstoneOperands[registerIndex]),
                   !OtoolListing.isGenericSystemRegister(otoolOperands[registerIndex]) {
                    return .systemRegisterNamedOnlyByOtool
                }
            }
            return nil
        }
    }

    /// An instruction's text after the rules, and the rules that changed it.
    struct CanonicalForm: Sendable {
        var mnemonic: String
        var operands: String
        var rules: Set<Rule> = []

        var text: String {
            operands.isEmpty ? mnemonic : "\(mnemonic) \(operands)"
        }
    }

    static let branchMnemonics: Set<String> = ["b", "bl", "cbz", "cbnz", "tbz", "tbnz"]

    /// Whether the instruction's last operand is a branch or call target:
    /// `b`, `bl`, `b.<cond>`, `bc.<cond>`, `cbz`, `cbnz`, `tbz`, `tbnz`.
    static func isBranch(_ mnemonic: String) -> Bool {
        branchMnemonics.contains(mnemonic) || mnemonic.hasPrefix("b.") || mnemonic.hasPrefix("bc.")
    }

    /// Mnemonics whose last operand is a PC-relative literal address when it is
    /// not a memory operand.
    static let literalLoadMnemonics: Set<String> = ["ldr", "ldrsw", "prfm"]

    /// otool's line with the rules applied. `capstoneTarget` picks, of the
    /// addresses a symbolic branch target stands for, the one capstone computed.
    static func canonicalOtoolForm(of line: Line, symbols: SymbolAddresses, capstoneTarget: UInt64?) -> CanonicalForm {
        var form = CanonicalForm(mnemonic: line.mnemonic, operands: line.operands)
        if line.comment != nil {
            form.rules.insert(.commentRemoved)
        }
        var operands = splitOperands(line.operands)
        if isBranch(line.mnemonic), let target = operands.last, !target.hasPrefix("0x") {
            let candidates = symbols.addresses(ofSymbolicOperand: target)
            let resolved = capstoneTarget.flatMap { candidates.contains($0) ? $0 : nil }
                ?? (candidates.count == 1 ? candidates.first : nil)
            if let resolved {
                operands[operands.count - 1] = addressText(resolved)
                form.rules.insert(.symbolicTargetResolved)
            }
        } else if line.mnemonic == "adrp", operands.count == 2, let pages = Int64(operands[1]) {
            operands[1] = addressText(adrpPage(at: line.address, pages: pages))
            form.rules.insert(.adrpPageCountToAddress)
        } else if line.mnemonic == "adr", operands.count == 2, let offset = immediate(operands[1]) {
            operands[1] = addressText(UInt64(bitPattern: Int64(bitPattern: line.address) &+ offset))
            form.rules.insert(.adrOffsetToAddress)
        }
        form.operands = operands.joined(separator: ", ")
        applyImmediateRadix(to: &form)
        applySystemRegisterCase(to: &form)
        return form
    }

    /// capstone's text with the rules applied. `otoolUsesGenericVectorSyntax`
    /// says otool printed arrangements on the registers itself.
    static func canonicalCapstoneForm(mnemonic: String, operands: String, otoolUsesGenericVectorSyntax: Bool) -> CanonicalForm {
        var form = CanonicalForm(mnemonic: mnemonic, operands: operands)
        if !otoolUsesGenericVectorSyntax, let apple = appleVectorForm(mnemonic: mnemonic, operands: operands) {
            form.mnemonic = apple.mnemonic
            form.operands = apple.operands
            form.rules.insert(.appleVectorSyntax)
        }
        if isBranch(mnemonic) || mnemonic == "adrp" || mnemonic == "adr" {
            var parts = splitOperands(form.operands)
            if parts.last == "0" {
                parts[parts.count - 1] = "0x0"
                form.operands = parts.joined(separator: ", ")
                form.rules.insert(.zeroAddress)
            }
        }
        applyImmediateRadix(to: &form)
        applySystemRegisterCase(to: &form)
        return form
    }

    /// `s3_3_c4_c0_3`: a system register written as its encoding.
    static func isGenericSystemRegister(_ operand: String) -> Bool {
        let parts = operand.lowercased().split(separator: "_")
        guard parts.count == 5 else { return false }
        return parts[0].hasPrefix("s") && parts[2].hasPrefix("c") && parts[3].hasPrefix("c")
            && [parts[0].dropFirst(), parts[1], parts[2].dropFirst(), parts[3].dropFirst(), parts[4]].allSatisfy { !$0.isEmpty && $0.allSatisfy(\.isNumber) }
    }

    private static func applySystemRegisterCase(to form: inout CanonicalForm) {
        guard form.mnemonic == "mrs" || form.mnemonic == "msr" else { return }
        let lowercased = form.operands.lowercased()
        if lowercased != form.operands {
            form.operands = lowercased
            form.rules.insert(.systemRegisterCase)
        }
    }

    /// Whether `operands` carries an arrangement on a vector register (`v1.2s`).
    static func usesGenericVectorSyntax(_ operands: String) -> Bool {
        operands.contains(".") && appleVectorForm(mnemonic: "", operands: operands) != nil
    }

    static func adrpPage(at address: UInt64, pages: Int64) -> UInt64 {
        UInt64(bitPattern: Int64(bitPattern: address & ~0xFFF) &+ (pages << 12))
    }

    private static func applyImmediateRadix(to form: inout CanonicalForm) {
        let decimal = decimalImmediates(form.operands)
        if decimal != form.operands {
            form.operands = decimal
            form.rules.insert(.immediateRadix)
        }
    }

    /// Every `#` integer immediate of `operands` written in decimal; floating-point
    /// immediates (`#1.00000000`) are left alone.
    static func decimalImmediates(_ operands: String) -> String {
        guard operands.contains("#") else { return operands }
        var result = ""
        var characters = Array(operands)[...]
        while let character = characters.first {
            characters = characters.dropFirst()
            result.append(character)
            guard character == "#" else { continue }
            var index = characters.startIndex
            while index < characters.endIndex, characters[index].isHexDigit || characters[index] == "x" || characters[index] == "-" {
                index += 1
            }
            if index < characters.endIndex, characters[index] == "." {
                continue
            }
            var digits = characters[characters.startIndex ..< index]
            let sign = digits.first == "-" ? "-" : ""
            digits = digits.drop(while: { $0 == "-" })
            let magnitude = digits.starts(with: ["0", "x"])
                ? UInt64(String(digits.dropFirst(2)), radix: 16)
                : UInt64(String(digits))
            if let magnitude {
                result += sign + String(magnitude)
                characters = characters[index...]
            }
        }
        return result
    }

    /// capstone's generic vector syntax rewritten into Apple's, or `nil` when the
    /// operands name no vector register with an arrangement.
    static func appleVectorForm(mnemonic: String, operands: String) -> (mnemonic: String, operands: String)? {
        guard operands.contains(".") else { return nil }
        var firstArrangement: String?
        var result = ""
        var characters = Array(operands)[...]
        while let character = characters.first {
            // A vector register: `v` and digits at a word start, then `.arrangement`.
            if character == "v", result.last.map({ !$0.isLetter && !$0.isNumber && $0 != "_" }) ?? true {
                var registerEnd = characters.index(after: characters.startIndex)
                while registerEnd < characters.endIndex, characters[registerEnd].isNumber {
                    registerEnd += 1
                }
                if registerEnd > characters.startIndex + 1, registerEnd < characters.endIndex, characters[registerEnd] == "." {
                    var arrangementEnd = registerEnd + 1
                    while arrangementEnd < characters.endIndex, characters[arrangementEnd].isLetter || characters[arrangementEnd].isNumber {
                        arrangementEnd += 1
                    }
                    let arrangement = String(characters[(registerEnd + 1) ..< arrangementEnd])
                    if !arrangement.isEmpty {
                        if firstArrangement == nil { firstArrangement = arrangement }
                        result += String(characters[characters.startIndex ..< registerEnd])
                        characters = characters[arrangementEnd...]
                        continue
                    }
                }
            }
            result.append(character)
            characters = characters.dropFirst()
        }
        guard let firstArrangement else { return nil }
        let destination = splitOperands(result).first ?? ""
        if mnemonic == "mov" || mnemonic == "dup", isScalarFloatingPointRegister(destination) {
            return (mnemonic, result)
        }
        return (mnemonic + "." + firstArrangement, result)
    }

    /// `b0`…`b31`, `h…`, `s…`, `d…`, `q…`.
    static func isScalarFloatingPointRegister(_ operand: String) -> Bool {
        guard let first = operand.first, "bhsdq".contains(first) else { return false }
        let number = operand.dropFirst()
        return !number.isEmpty && number.allSatisfy(\.isNumber)
    }
}

#endif
