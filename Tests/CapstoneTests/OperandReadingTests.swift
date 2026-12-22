#if CAPSTONE_HAS_AARCH64
import Ccapstone
import Testing
@testable import Capstone

/// Reading operands by index, on details filled in by hand: no real instruction has
/// enough operands to reach every slot of capstone's array, so a slot read from the
/// wrong place would go unnoticed with decoded ones.
@Suite("Operand reading")
struct OperandReadingTests {
    /// Lends `body` a view of an instruction with `count` immediate operands, the one
    /// at each index having the value 100 plus the index.
    private func withImmediateOperands<Result>(
        count: Int,
        identifier: UInt32 = AArch64Ins.add.rawValue,
        _ body: (borrowing InstructionView<AArch64>) throws -> Result
    ) rethrows -> Result {
        var details = cs_aarch64()
        details.op_count = UInt8(count)
        withUnsafeMutableBytes(of: &details.operands) { bytes in
            let operands = bytes.bindMemory(to: cs_aarch64_op.self)
            for index in 0 ..< count {
                operands[index].type = AARCH64_OP_IMM
                operands[index].imm = Int64(100 + index)
            }
        }
        var detail = cs_detail()
        detail.aarch64 = details
        return try withUnsafeMutablePointer(to: &detail) { detailPointer in
            var instruction = cs_insn()
            instruction.id = identifier
            instruction.detail = detailPointer
            return try withUnsafePointer(to: instruction) { instructionPointer in
                try body(InstructionView(
                    instruction: instructionPointer,
                    handle: 0,
                    entryBytes: UnsafeRawBufferPointer(start: nil, count: 0)
                ))
            }
        }
    }

    /// `NUM_AARCH64_OPS` in aarch64.h. When capstone raises it, the view's operand
    /// switch needs the new slots.
    @Test("capstone's operand array has the sixteen slots the view reads")
    func operandCapacity() {
        #expect(NUM_AARCH64_OPS == 16)
    }

    @Test("each index reads the operand in its own slot", arguments: 0 ..< 16)
    func operandAtIndex(index: Int) {
        let value = withImmediateOperands(count: 16) { $0.operand(at: index).immediateValue }
        #expect(value == Int64(100 + index))
    }

    @Test("the operands are the slots in order, as many as capstone counts", arguments: [0, 1, 3, 16])
    func operandsInOrder(count: Int) {
        let values = withImmediateOperands(count: count) { $0.operands.map(\.immediateValue) }
        #expect(values == (0 ..< count).map { Int64(100 + $0) })
    }

    /// An `id` of 0 marks a data entry, whose detail buffer holds whatever the last
    /// decoding attempt left.
    @Test("a data entry has no operands whatever its detail buffer holds")
    func dataEntry() {
        let (count, operands) = withImmediateOperands(count: 3, identifier: 0) { ($0.operandCount, $0.operands.count) }
        #expect(count == 0)
        #expect(operands == 0)
    }

    #if os(macOS) || os(Linux) || os(Windows)
    @Test("reading a slot past the operand count traps")
    func slotPastCountTraps() async {
        await #expect(processExitsWith: .failure) {
            _ = OperandReadingTests().withImmediateOperands(count: 3) { $0.operand(at: 3).immediateValue }
        }
    }
    #endif
}
#endif
