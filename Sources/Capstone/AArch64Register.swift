#if CAPSTONE_HAS_AARCH64

// What capstone's register identifiers leave to be worked out: `w5` and `x5` are
// unrelated constants in aarch64.h, which says nothing about their number, their
// width, or that one is half of the other.

extension AArch64Reg {
    /// The number of a general-purpose register: 5 for both `x5` and `w5`, 29 for
    /// `fp` and 30 for `lr`.
    ///
    /// `nil` for every other register. That includes the stack pointer and the zero
    /// register, which instructions both encode as 31.
    public var generalPurposeNumber: Int? {
        switch self {
        case .fp: 29
        case .lr: 30
        default: offset(from: .x0, through: .x28) ?? offset(from: .w0, through: .w30)
        }
    }

    /// The number of a vector register: 7 for `b7`, `h7`, `s7`, `d7`, `q7` and `z7`,
    /// which share one physical register.
    ///
    /// `nil` for every other register, the lists of several registers among them.
    public var vectorNumber: Int? {
        floatingPointNumber ?? offset(from: .z0, through: .z31)
    }

    /// The width of the register in bits: 32 for `w5`, 64 for `x5` and `sp`, 128 for
    /// `q7`.
    ///
    /// `nil` when the register has no fixed width, as the scalable `z7` does not, or
    /// is not a general-purpose, stack pointer, zero or floating-point register.
    public var bitWidth: Int? {
        switch self {
        case .sp, .xzr: 64
        case .wsp, .wzr: 32
        default:
            if generalPurposeNumber != nil {
                offset(from: .w0, through: .w30) == nil ? 64 : 32
            } else if offset(from: .b0, through: .b31) != nil {
                8
            } else if offset(from: .h0, through: .h31) != nil {
                16
            } else if offset(from: .s0, through: .s31) != nil {
                32
            } else if offset(from: .d0, through: .d31) != nil {
                64
            } else if offset(from: .q0, through: .q31) != nil {
                128
            } else {
                nil
            }
        }
    }

    /// The register this one is the low part of: `x5` for `w5`, `sp` for `wsp`,
    /// `xzr` for `wzr` and `q7` for `s7`. The register itself when it is not part of
    /// a wider one of fixed width.
    public var fullWidth: AArch64Reg {
        switch self {
        case .wsp: .sp
        case .wzr: .xzr
        case .w29: .fp
        case .w30: .lr
        default:
            if let number = offset(from: .w0, through: .w28) {
                AArch64Reg.x0.advanced(by: number)
            } else if let floatingPointNumber {
                AArch64Reg.q0.advanced(by: floatingPointNumber)
            } else {
                self
            }
        }
    }

    /// The number of a vector register of fixed width, `b0` to `q31`.
    private var floatingPointNumber: Int? {
        offset(from: .b0, through: .b31)
            ?? offset(from: .h0, through: .h31)
            ?? offset(from: .s0, through: .s31)
            ?? offset(from: .d0, through: .d31)
            ?? offset(from: .q0, through: .q31)
    }

    /// How many registers after `first` this one comes, or `nil` when it is not
    /// between `first` and `last`. aarch64.h numbers each family of registers
    /// consecutively; `AArch64RegisterTests` checks that it still does.
    private func offset(from first: AArch64Reg, through last: AArch64Reg) -> Int? {
        guard rawValue >= first.rawValue, rawValue <= last.rawValue else {
            return nil
        }
        return Int(rawValue - first.rawValue)
    }

    /// The register `distance` after this one in aarch64.h.
    private func advanced(by distance: Int) -> AArch64Reg {
        enumCast(Int(rawValue) + distance)
    }
}
#endif
