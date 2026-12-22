#if CAPSTONE_HAS_AARCH64
import Testing
import Capstone

/// The numbers and widths of registers. What a register is comes from its name in
/// aarch64.h, which the generated case keeps: `w5` is number 5 of the 32-bit
/// general-purpose registers. The widths are those of the A64 register names.
@Suite("AArch64 registers")
struct AArch64RegisterTests {
    /// Every register aarch64.h has, by name.
    private static let registersByName: [String: AArch64Reg] = Dictionary(
        uniqueKeysWithValues: (0 ... UInt16.max).compactMap(AArch64Reg.init(rawValue:)).map { (String(describing: $0), $0) }
    )

    private func register(_ name: String) throws -> AArch64Reg {
        try #require(Self.registersByName[name], "aarch64.h has no register \(name)")
    }

    @Test("general-purpose registers have the number and width of their name", arguments: 0 ... 30)
    func generalPurposeRegisters(number: Int) throws {
        // aarch64.h spells x29 and x30 fp and lr.
        let doubleword = try register([29: "fp", 30: "lr"][number] ?? "x\(number)")
        let word = try register("w\(number)")

        #expect(doubleword.generalPurposeNumber == number)
        #expect(word.generalPurposeNumber == number)
        #expect(doubleword.bitWidth == 64)
        #expect(word.bitWidth == 32)
        #expect(doubleword.fullWidth == doubleword)
        #expect(word.fullWidth == doubleword)
        #expect(doubleword.vectorNumber == nil)
        #expect(word.vectorNumber == nil)
    }

    @Test("floating-point registers have the number and width of their name", arguments: 0 ... 31)
    func floatingPointRegisters(number: Int) throws {
        let quadword = try register("q\(number)")
        for (prefix, bitWidth) in [("b", 8), ("h", 16), ("s", 32), ("d", 64), ("q", 128)] {
            let register = try register("\(prefix)\(number)")
            #expect(register.vectorNumber == number)
            #expect(register.bitWidth == bitWidth)
            #expect(register.fullWidth == quadword)
            #expect(register.generalPurposeNumber == nil)
        }
    }

    @Test("scalable vector registers have a number and no fixed width", arguments: 0 ... 31)
    func scalableVectorRegisters(number: Int) throws {
        let register = try register("z\(number)")
        #expect(register.vectorNumber == number)
        #expect(register.bitWidth == nil)
        #expect(register.fullWidth == register)
        #expect(register.generalPurposeNumber == nil)
    }

    /// Instructions encode both the stack pointer and the zero register as 31, so a
    /// number could not tell them apart.
    @Test("the stack pointer and the zero register have a width and no number", arguments: [
        (AArch64Reg.sp, 64, AArch64Reg.sp),
        (.wsp, 32, .sp),
        (.xzr, 64, .xzr),
        (.wzr, 32, .xzr),
    ])
    func stackPointerAndZeroRegister(register: AArch64Reg, bitWidth: Int, fullWidth: AArch64Reg) {
        #expect(register.generalPurposeNumber == nil)
        #expect(register.vectorNumber == nil)
        #expect(register.bitWidth == bitWidth)
        #expect(register.fullWidth == fullWidth)
    }

    /// Whatever the tests above do not name: register lists such as `x0X1`,
    /// predicates, matrix tiles and system registers.
    @Test("every other register has no number and no width")
    func otherRegisters() {
        let numbered = Set(
            (0 ... 30).flatMap { ["x\($0)", "w\($0)"] }
                + (0 ... 31).flatMap { number in ["b", "h", "s", "d", "q", "z"].map { "\($0)\(number)" } }
                + ["fp", "lr", "sp", "wsp", "xzr", "wzr"]
        )
        let others = Self.registersByName.filter { !numbered.contains($0.key) }
        #expect(others.keys.contains("x0X1") && others.keys.contains("p0") && others.keys.contains("nzcv"))

        for (name, register) in others {
            #expect(register.generalPurposeNumber == nil, "\(name)")
            #expect(register.vectorNumber == nil, "\(name)")
            #expect(register.bitWidth == nil, "\(name)")
            #expect(register.fullWidth == register, "\(name)")
        }
    }

    @Test("register aliases are the registers they name")
    func aliases() {
        #expect(AArch64Reg.x29.generalPurposeNumber == 29)
        #expect(AArch64Reg.x30.generalPurposeNumber == 30)
        #expect(AArch64Reg.ip0.generalPurposeNumber == 16)
        #expect(AArch64Reg.ip1.generalPurposeNumber == 17)
    }
}
#endif
