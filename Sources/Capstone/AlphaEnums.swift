#if CAPSTONE_HAS_ALPHA
// For Capstone Engine. AUTO-GENERATED FILE, DO NOT EDIT (Alpha)

/// > Group of Alpha instructions
public enum AlphaGrp: UInt8, Sendable {
    /// = CS_GRP_INVALID
    case invalid = 0
    /// = CS_GRP_CALL
    case call = 1
    /// = CS_GRP_JUMP
    case jump = 2
    /// = CS_GRP_BRANCH_RELATIVE
    case branchRelative = 3
    /// = mark the end of the list of groups
    case ending = 4
}

/// > Alpha instruction
public enum AlphaIns: UInt32, Sendable {
    case invalid = 0
    case addl = 1
    case addq = 2
    case addsssu = 3
    case addtssu = 4
    case and = 5
    case beq = 6
    case bge = 7
    case bgt = 8
    case bic = 9
    case bis = 10
    case blbc = 11
    case blbs = 12
    case ble = 13
    case blt = 14
    case bne = 15
    case br = 16
    case bsr = 17
    case cmoveq = 18
    case cmovge = 19
    case cmovgt = 20
    case cmovlbc = 21
    case cmovlbs = 22
    case cmovle = 23
    case cmovlt = 24
    case cmovne = 25
    case cmpbge = 26
    case cmpeq = 27
    case cmple = 28
    case cmplt = 29
    case cmpteqssu = 30
    case cmptlessu = 31
    case cmptltssu = 32
    case cmptunssu = 33
    case cmpule = 34
    case cmpult = 35
    case callPal = 36
    case condBranch = 37
    case cpyse = 38
    case cpysn = 39
    case cpys = 40
    case ctlz = 41
    case ctpop = 42
    case cttz = 43
    case cvtqsssui = 44
    case cvtqtssui = 45
    case cvtstss = 46
    case cvttqssvc = 47
    case cvttsssui = 48
    case divsssu = 49
    case divtssu = 50
    case ecb = 51
    case eqv = 52
    case excb = 53
    case extbl = 54
    case extlh = 55
    case extll = 56
    case extqh = 57
    case extql = 58
    case extwh = 59
    case extwl = 60
    case fbeq = 61
    case fbge = 62
    case fbgt = 63
    case fble = 64
    case fblt = 65
    case fbne = 66
    case fcmoveq = 67
    case fcmovge = 68
    case fcmovgt = 69
    case fcmovle = 70
    case fcmovlt = 71
    case fcmovne = 72
    case fetch = 73
    case fetchM = 74
    case ftois = 75
    case ftoit = 76
    case insbl = 77
    case inslh = 78
    case insll = 79
    case insqh = 80
    case insql = 81
    case inswh = 82
    case inswl = 83
    case itofs = 84
    case itoft = 85
    case jmp = 86
    case jsr = 87
    case jsrCoroutine = 88
    case lda = 89
    case ldah = 90
    case ldbu = 91
    case ldl = 92
    case ldlL = 93
    case ldq = 94
    case ldqL = 95
    case ldqU = 96
    case lds = 97
    case ldt = 98
    case ldwu = 99
    case mb = 100
    case mskbl = 101
    case msklh = 102
    case mskll = 103
    case mskqh = 104
    case mskql = 105
    case mskwh = 106
    case mskwl = 107
    case mull = 108
    case mulq = 109
    case mulsssu = 110
    case multssu = 111
    case ornot = 112
    case rc = 113
    case ret = 114
    case rpcc = 115
    case rs = 116
    case s4addl = 117
    case s4addq = 118
    case s4subl = 119
    case s4subq = 120
    case s8addl = 121
    case s8addq = 122
    case s8subl = 123
    case s8subq = 124
    case sextb = 125
    case sextw = 126
    case sll = 127
    case sqrtsssu = 128
    case sqrttssu = 129
    case sra = 130
    case srl = 131
    case stb = 132
    case stl = 133
    case stlC = 134
    case stq = 135
    case stqC = 136
    case stqU = 137
    case sts = 138
    case stt = 139
    case stw = 140
    case subl = 141
    case subq = 142
    case subsssu = 143
    case subtssu = 144
    case trapb = 145
    case umulh = 146
    case wh64 = 147
    case wh64en = 148
    case wmb = 149
    case xor = 150
    case zapnot = 151
    /// <-- mark the end of the list of instructions
    case ending = 152
}

/// > Operand type for instruction's operands
public enum AlphaOp: UInt32, Sendable {
    /// CS_OP_INVALID (Uninitialized).
    case invalid = 0
    /// CS_OP_REG (Register operand).
    case reg = 1
    /// CS_OP_IMM (Immediate operand).
    case imm = 2
}

/// > Alpha registers
public enum AlphaReg: UInt16, Sendable {
    case invalid = 0
    case f0 = 1
    case f1 = 2
    case f2 = 3
    case f3 = 4
    case f4 = 5
    case f5 = 6
    case f6 = 7
    case f7 = 8
    case f8 = 9
    case f9 = 10
    case f10 = 11
    case f11 = 12
    case f12 = 13
    case f13 = 14
    case f14 = 15
    case f15 = 16
    case f16 = 17
    case f17 = 18
    case f18 = 19
    case f19 = 20
    case f20 = 21
    case f21 = 22
    case f22 = 23
    case f23 = 24
    case f24 = 25
    case f25 = 26
    case f26 = 27
    case f27 = 28
    case f28 = 29
    case f29 = 30
    case f30 = 31
    case f31 = 32
    case r0 = 33
    case r1 = 34
    case r2 = 35
    case r3 = 36
    case r4 = 37
    case r5 = 38
    case r6 = 39
    case r7 = 40
    case r8 = 41
    case r9 = 42
    case r10 = 43
    case r11 = 44
    case r12 = 45
    case r13 = 46
    case r14 = 47
    case r15 = 48
    case r16 = 49
    case r17 = 50
    case r18 = 51
    case r19 = 52
    case r20 = 53
    case r21 = 54
    case r22 = 55
    case r23 = 56
    case r24 = 57
    case r25 = 58
    case r26 = 59
    case r27 = 60
    case r28 = 61
    case r29 = 62
    case r30 = 63
    case r31 = 64
    /// 65
    case ending = 65
}

#endif
