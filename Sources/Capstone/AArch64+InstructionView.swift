#if CAPSTONE_HAS_AARCH64
import Foundation
internal import Ccapstone

extension InstructionView where Architecture == AArch64 {
    /// The number of operands; 0 for data entries.
    public var operandCount: Int {
        guard let aarch64 = unsafe details?.pointee.aarch64 else {
            return 0
        }
        let capacity = MemoryLayout.size(ofValue: aarch64.operands) / MemoryLayout<cs_aarch64_op>.stride
        return min(Int(aarch64.op_count), capacity)
    }

    /// The operand at `index`, counted in printed order. `index` must be less than
    /// `operandCount`.
    public func operand(at index: Int) -> AArch64.Operand {
        let operandCount = operandCount
        precondition(index >= 0 && index < operandCount, "operand index \(index) is outside 0 ..< \(operandCount)")
        return AArch64.Operand(capstoneOperand: capstoneOperand(at: index))
    }

    /// The operands, in printed order; empty for data entries.
    ///
    /// An alias has its own operands, `mov x0, x1` two of them, unless the engine
    /// was created with `details: .realInstruction`.
    public var operands: [AArch64.Operand] {
        (0 ..< operandCount).map { index in
            AArch64.Operand(capstoneOperand: capstoneOperand(at: index))
        }
    }

    /// capstone's struct for the operand at `index`, which must be less than
    /// `operandCount`.
    ///
    /// A switch over the array's elements, which Swift imports as a tuple: indexing
    /// the array as a whole copies all sixteen first, 1152 bytes, and there is no
    /// pointing into it, since `aarch64` is a member of an anonymous union and those
    /// are imported as computed properties.
    private func capstoneOperand(at index: Int) -> cs_aarch64_op {
        guard let details = unsafe details else {
            preconditionFailure("a data entry has no operands")
        }
        return switch index {
        case 0: unsafe details.pointee.aarch64.operands.0
        case 1: unsafe details.pointee.aarch64.operands.1
        case 2: unsafe details.pointee.aarch64.operands.2
        case 3: unsafe details.pointee.aarch64.operands.3
        case 4: unsafe details.pointee.aarch64.operands.4
        case 5: unsafe details.pointee.aarch64.operands.5
        case 6: unsafe details.pointee.aarch64.operands.6
        case 7: unsafe details.pointee.aarch64.operands.7
        case 8: unsafe details.pointee.aarch64.operands.8
        case 9: unsafe details.pointee.aarch64.operands.9
        case 10: unsafe details.pointee.aarch64.operands.10
        case 11: unsafe details.pointee.aarch64.operands.11
        case 12: unsafe details.pointee.aarch64.operands.12
        case 13: unsafe details.pointee.aarch64.operands.13
        case 14: unsafe details.pointee.aarch64.operands.14
        case 15: unsafe details.pointee.aarch64.operands.15
        default: preconditionFailure("capstone's operand array has no slot \(index)")
        }
    }

    /// The groups the instruction belongs to, such as `.jump` for branches.
    public var groups: [AArch64Grp] {
        guard let details = unsafe details else {
            return []
        }
        return unsafe elements(of: details.pointee.groups, count: Int(details.pointee.groups_count), as: UInt8.self)
            .compactMap(AArch64Grp.init(rawValue:))
    }

    /// The condition the instruction executes under, such as `.eq` for `b.eq`, or
    /// `nil` when it is unconditional.
    public var conditionCode: AArch64CondCode? {
        guard let details = unsafe details else {
            return nil
        }
        return unsafe optionalEnumCast(details.pointee.aarch64.cc, ignoring: AArch64CC_Invalid)
    }

    /// Whether the instruction sets the condition flags, as `cmp` and `adds` do.
    public var updatesFlags: Bool {
        unsafe details?.pointee.aarch64.update_flags ?? false
    }

    /// For an instruction that writes back its base register, whether it does so
    /// after the access (`[x1], #8`) rather than before it (`[x1, #8]!`).
    ///
    /// Only meaningful when `writesBackBaseRegister` is `true`. The memory operand's
    /// `displacement` is then the step added to the base register, with two
    /// exceptions where it is 0: a step in a register, `[x0], x1`, is the operand
    /// after the memory operand, and the fixed step of `ldapr` and `ldiapp`,
    /// `[x1], #8`, is only in `operandsText`.
    public var isPostIndex: Bool {
        guard let details = unsafe details else {
            return false
        }
        return unsafe details.pointee.aarch64.post_index
            || (details.pointee.writeback && printsPostIndexedAccess)
    }

    /// Whether the instruction writes the updated address back into the base
    /// register of its memory operand, pre-indexed as in `[x1, #8]!` or post-indexed
    /// as in `[x1], #8`.
    ///
    /// capstone's own `writeback` flag is not this: it is set whenever an operand is
    /// tied to another, which `movk`, `bfi` and `cas` also have. Pre-indexing has no
    /// field of its own and is read off the printed operands, where `]!` marks it and
    /// nothing else.
    public var writesBackBaseRegister: Bool {
        guard let details = unsafe details, unsafe details.pointee.writeback else {
            return false
        }
        return isPostIndex || operandsText.contains("]!")
    }

    /// Whether the printed operands have the shape only a post-indexed access has:
    /// brackets around nothing but the base register, and the step after them.
    ///
    /// capstone's `post_index` misses steps in a register, steps that are fixed text,
    /// and negative steps printed as unsigned numbers. Other brackets with an operand
    /// after them hold the index of a vector element, `v0.s[1], w1`, which starts with
    /// a digit, or the slice of a matrix, `za.d[w8, 0], …`, which has a comma.
    private var printsPostIndexedAccess: Bool {
        operandsText.split(separator: "[", omittingEmptySubsequences: false).dropFirst().contains { text in
            guard let end = text.firstIndex(of: "]"), text[end...].hasPrefix("], ") else {
                return false
            }
            return text.first?.isNumber == false && !text[..<end].contains(",")
        }
    }

    /// Registers the instruction reads without naming them as operands, such as
    /// `nzcv` for `b.eq`.
    public var implicitRegistersRead: [AArch64Reg] {
        guard let details = unsafe details else {
            return []
        }
        return unsafe elements(of: details.pointee.regs_read, count: Int(details.pointee.regs_read_count), as: UInt16.self)
            .compactMap(AArch64Reg.init(rawValue:))
    }

    /// Registers the instruction writes without naming them as operands, such as
    /// `lr` for `bl` and `nzcv` for `cmp`.
    public var implicitRegistersWritten: [AArch64Reg] {
        guard let details = unsafe details else {
            return []
        }
        return unsafe elements(of: details.pointee.regs_write, count: Int(details.pointee.regs_write_count), as: UInt16.self)
            .compactMap(AArch64Reg.init(rawValue:))
    }

    /// Every register the instruction reads and writes, operands and implicit ones
    /// alike, as capstone's `cs_regs_access` works them out.
    ///
    /// A method rather than a property because capstone computes the lists on each
    /// call, through the engine.
    public func registersAccessed() -> (read: [AArch64Reg], written: [AArch64Reg]) {
        guard unsafe details != nil else {
            return ([], [])
        }
        // capstone fills two fixed arrays of 64 registers, which only live for this
        // call; on the stack they cost no allocation, and `decode` makes this call
        // for every instruction it copies.
        let capacity = MemoryLayout<cs_regs>.size / MemoryLayout<UInt16>.stride
        return withUnsafeTemporaryAllocation(of: UInt16.self, capacity: capacity) { read in
            withUnsafeTemporaryAllocation(of: UInt16.self, capacity: capacity) { written in
                var readCount: UInt8 = 0
                var writtenCount: UInt8 = 0
                let error = unsafe cs_regs_access(
                    handle, instruction, read.baseAddress, &readCount, written.baseAddress, &writtenCount
                )
                guard error == CS_ERR_OK else {
                    return ([], [])
                }
                return unsafe (
                    read.prefix(Int(readCount)).compactMap(AArch64Reg.init(rawValue:)),
                    written.prefix(Int(writtenCount)).compactMap(AArch64Reg.init(rawValue:))
                )
            }
        }
    }
}
#endif
