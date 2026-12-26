#if CAPSTONE_HAS_AARCH64
import Testing
import Capstone

/// What capstone v6 reports about an instruction beyond v5's fields: aliases,
/// legality, real-instruction details, base-register write-back and Apple's
/// proprietary instructions. Expected values come from the A64 encodings and their
/// alias definitions in the Arm architecture reference, and from capstone's aarch64.h.
@Suite("Instruction information")
struct InstructionInformationTests {
    @Test("an alias reports both the alias and the real instruction")
    func aliasAndRealInstruction() throws {
        // mov x0, x1 — an alias of orr x0, xzr, x1
        let (identifier, alias) = try withFirstInstruction([0xE0, 0x03, 0x01, 0xAA]) {
            ($0.identifier, $0.alias)
        }
        #expect(identifier == .orr)
        #expect(alias == .aliasMov)
    }

    @Test("an instruction printed in its own form has no alias")
    func notAnAlias() throws {
        // ldr x0, [x1, #8]
        let (identifier, alias) = try withFirstInstruction([0x20, 0x04, 0x40, 0xF9]) {
            ($0.identifier, $0.alias)
        }
        #expect(identifier == .ldr)
        #expect(alias == nil)
    }

    /// A load that writes back into its own transfer register decodes, but the
    /// architecture leaves its result unpredictable.
    @Test("a load writing back into its own transfer register is illegal", arguments: [
        // ldr x1, [x1, #8]!
        ([0x21, 0x8C, 0x40, 0xF8] as [UInt8], true),
        // ldr x0, [x1, #8]!
        ([0x20, 0x8C, 0x40, 0xF8], false),
    ])
    func illegalWriteBack(bytes: [UInt8], isIllegal: Bool) throws {
        #expect(try withFirstInstruction(bytes) { $0.isIllegal } == isIllegal)
    }

    /// The engine decodes every instruction into the same buffer. Before capstone
    /// 6.0.101, `cs_disasm_iter` never cleared the flag, so it stuck to every
    /// instruction after the first illegal one.
    @Test("an instruction after an illegal one is not illegal")
    func illegalDoesNotCarryOver() throws {
        let disassembler = try Disassembler<AArch64>()
        var flags: [Bool] = []
        disassembler.forEachInstruction(in: [
            0x21, 0x8C, 0x40, 0xF8, // ldr x1, [x1, #8]!
            0x20, 0x8C, 0x40, 0xF8, // ldr x0, [x1, #8]!
        ] as [UInt8], address: 0x1000) { instruction in
            flags.append(instruction.isIllegal)
        }
        #expect(flags == [true, false])
    }

    /// capstone's own `writeback` flag is set for any tied operand, which `movk`,
    /// `cas` and `bfi` have without touching a base register.
    @Test("write-back means a memory operand's base register is updated", arguments: [
        // ldr x0, [x1, #8]!
        ([0x20, 0x8C, 0x40, 0xF8] as [UInt8], true),
        // ldr x0, [x1], #8
        ([0x20, 0x84, 0x40, 0xF8], true),
        // stp x29, x30, [sp, #-0x10]!
        ([0xFD, 0x7B, 0xBF, 0xA9], true),
        // ldp x29, x30, [sp], #0x10
        ([0xFD, 0x7B, 0xC1, 0xA8], true),
        // ldr x0, [x1, #8]
        ([0x20, 0x04, 0x40, 0xF9], false),
        // movk x0, #1, lsl #16
        ([0x20, 0x00, 0xA0, 0xF2], false),
        // cas x0, x1, [x2]
        ([0x41, 0x7C, 0xA0, 0xC8], false),
        // bfi x0, x1, #8, #4
        ([0x20, 0x0C, 0x78, 0xB3], false),
        // ld1 { v0.b }[9], [x0]
        ([0x00, 0x04, 0x40, 0x4D], false),
        // mov v20.s[0], w30
        ([0xD4, 0x1F, 0x04, 0x4E], false),
        // fmla za.d[w8, 0, vgx2], { z0.d, z1.d }, z0.d
        ([0x00, 0x18, 0x60, 0xC1], false),
    ])
    func baseRegisterWriteBack(bytes: [UInt8], writesBack: Bool) throws {
        #expect(try withFirstInstruction(bytes) { $0.writesBackBaseRegister } == writesBack)
    }

    @Test("post-indexing is told apart from pre-indexing", arguments: [
        // ldr x0, [x1], #8
        ([0x20, 0x84, 0x40, 0xF8] as [UInt8], true),
        // ldr x0, [x1, #8]!
        ([0x20, 0x8C, 0x40, 0xF8], false),
    ])
    func postIndex(bytes: [UInt8], isPostIndex: Bool) throws {
        #expect(try withFirstInstruction(bytes) { $0.isPostIndex } == isPostIndex)
    }

    /// The step of a post-indexed access can be a register, and a few instructions
    /// have a fixed step that only their text shows. Encodings and texts are
    /// capstone's own cases in tests/MC/AArch64.
    @Test("a post-indexed access writes back whatever its step is", arguments: [
        // ld1 { v0.16b, v1.16b, v2.16b, v3.16b }, [x0], x1
        ([0x00, 0x20, 0xC1, 0x4C] as [UInt8], "[x0], x1"),
        // st1 { v0.16b, v1.16b, v2.16b }, [x0], x1
        ([0x00, 0x60, 0x81, 0x4C], "[x0], x1"),
        // ld4 { v0.16b, v1.16b, v2.16b, v3.16b }, [x0], x1
        ([0x00, 0x00, 0xC1, 0x4C], "[x0], x1"),
        // ld1r { v0.1d }, [x0], x3
        ([0x00, 0xCC, 0xC3, 0x0D], "[x0], x3"),
        // st1 { v31.s }[3], [sp], x6
        ([0xFF, 0x93, 0x86, 0x4D], "[sp], x6"),
        // ldapr x3, [x15], #8
        ([0xE3, 0x09, 0xC0, 0xD9], "[x15], #8"),
        // ldiapp x29, x5, [x21], #16
        ([0xBD, 0x0A, 0x45, 0xD9], "[x21], #16"),
    ])
    func postIndexedWriteBack(bytes: [UInt8], printedAccess: String) throws {
        let instruction = try #require(try Disassembler<AArch64>().decode(bytes, address: 0x1000).first)
        #expect(instruction.operandsText.hasSuffix(printedAccess))
        #expect(instruction.writesBackBaseRegister)
        #expect(instruction.isPostIndex)
    }

    /// Options that change how an operand prints: a negative step as an unsigned
    /// number, and x29 as `fp`.
    @Test("printing options do not change what write-back is reported", arguments: [
        // ldr x0, [x1], #-0x10
        [0x20, 0x04, 0x5F, 0xF8] as [UInt8],
        // ldp x29, x30, [sp], #-0x10
        [0xFD, 0x7B, 0xFF, 0xA8],
        // ld1 { v0.16b }, [x29], x1
        [0xA0, 0x73, 0xC1, 0x4C],
    ])
    func writeBackUnderPrintingOptions(bytes: [UInt8]) throws {
        let disassembler = try Disassembler<AArch64>(syntax: .capstoneRegisterAlias, unsignedImmediates: true)
        let instruction = try #require(disassembler.decode(bytes, address: 0x1000).first)
        #expect(instruction.writesBackBaseRegister)
        #expect(instruction.isPostIndex)
    }

    @Test("a step in a register is the operand after the memory operand")
    func registerStep() throws {
        // ld1r { v0.1d }, [x0], x3
        let operands = try withFirstInstruction([0x00, 0xCC, 0xC3, 0x0D]) { $0.operands }
        #expect(operands.last?.register == .x3)
        #expect(operands.dropLast().last?.memory?.base == .x0)
        #expect(operands.dropLast().last?.memory?.displacement == 0)
    }

    /// `zip` is the last real instruction in aarch64.h and `bfxil` the last alias, so
    /// one added anywhere before them moves their numbers. The generated enums hold
    /// the numbers of one capstone version; built with another, they name the wrong
    /// instructions without any error.
    @Test("instructions are numbered as in the capstone the enums come from")
    func instructionNumbering() throws {
        // zip { z0.q, z1.q }, z0.q, z0.q
        #expect(try withFirstInstruction([0x00, 0xD4, 0x20, 0xC1]) { $0.identifier } == .zip)
        // bfxil x0, x1, #8, #4
        #expect(try withFirstInstruction([0x20, 0x2C, 0x48, 0xB3]) { $0.alias } == .aliasBfxil)
    }

    /// Apple's AMX instructions sit in encoding space the architecture leaves
    /// unallocated, laid out as `0x00201000 | operation << 5 | operand`; operation 0
    /// is `ldx`, its operand a general-purpose register.
    @Test("Apple's proprietary instructions decode only in their mode")
    func appleProprietaryInstructions() throws {
        // ldx x0
        let bytes: [UInt8] = [0x00, 0x10, 0x20, 0x00]
        var decodedWithoutMode = 0
        try Disassembler<AArch64>().forEachInstruction(in: bytes, address: 0x1000) { _ in
            decodedWithoutMode += 1
        }
        #expect(decodedWithoutMode == 0)

        let (identifier, operandsText) = try withFirstInstruction(bytes, mode: [.littleEndian, .appleProprietary]) {
            ($0.identifier, $0.operandsText)
        }
        #expect(identifier == .ldx)
        #expect(operandsText == "x0")
    }
}
#endif
