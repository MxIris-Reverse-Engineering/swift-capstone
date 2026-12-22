#if CAPSTONE_HAS_ARM
// For Capstone Engine. AUTO-GENERATED FILE, DO NOT EDIT (Arm)

/// Mask values for IT and VPT Blocks, to be used by MCOperands. Note that this is different from the "real" encoding used by the instructions. In this encoding, the lowest set bit indicates the end of the encoding, and above that, "1" indicates an else, while "0" indicates a then. Tx = x100 Txy = xy10 Txyz = xyz1
public enum Arm: UInt32, Sendable {
    case predblockmaskinvalid = 0
    /// 0b0001
    case tttt = 1
    /// 0b0010
    case ttt = 2
    /// 0b0011
    case ttte = 3
    /// 0b0100
    case tt = 4
    /// 0b0101
    case ttet = 5
    /// 0b0110
    case tte = 6
    /// 0b0111
    case ttee = 7
    /// 0b1000
    case t = 8
    /// 0b1001
    case tett = 9
    /// 0b1010
    case tet = 10
    /// 0b1011
    case tete = 11
    /// 0b1100
    case te = 12
    /// 0b1101
    case teet = 13
    /// 0b1110
    case tee = 14
    /// 0b1111
    case teee = 15
}

/// From LLVM docs: The values here come from B9.2.3 of the ARM ARM, where bits 4-0 are SysM field and bit 5 is R.
public enum ArmBankedregElr: UInt32, Sendable {
    case hyp = 30
}

/// From LLVM docs: The values here come from B9.2.3 of the ARM ARM, where bits 4-0 are SysM field and bit 5 is R.
public enum ArmBankedregLr: UInt32, Sendable {
    case usr = 6
    case fiq = 14
    case irq = 16
    case svc = 18
    case abt = 20
    case und = 22
    case mon = 28
}

/// From LLVM docs: The values here come from B9.2.3 of the ARM ARM, where bits 4-0 are SysM field and bit 5 is R.
public enum ArmBankedregR10: UInt32, Sendable {
    case usr = 2
    case fiq = 10
}

/// From LLVM docs: The values here come from B9.2.3 of the ARM ARM, where bits 4-0 are SysM field and bit 5 is R.
public enum ArmBankedregR11: UInt32, Sendable {
    case usr = 3
    case fiq = 11
}

/// From LLVM docs: The values here come from B9.2.3 of the ARM ARM, where bits 4-0 are SysM field and bit 5 is R.
public enum ArmBankedregR12: UInt32, Sendable {
    case usr = 4
    case fiq = 12
}

/// From LLVM docs: The values here come from B9.2.3 of the ARM ARM, where bits 4-0 are SysM field and bit 5 is R.
public enum ArmBankedregR8: UInt32, Sendable {
    case usr = 0
    case fiq = 8
}

/// From LLVM docs: The values here come from B9.2.3 of the ARM ARM, where bits 4-0 are SysM field and bit 5 is R.
public enum ArmBankedregR9: UInt32, Sendable {
    case usr = 1
    case fiq = 9
}

/// From LLVM docs: The values here come from B9.2.3 of the ARM ARM, where bits 4-0 are SysM field and bit 5 is R.
public enum ArmBankedregSp: UInt32, Sendable {
    case usr = 5
    case fiq = 13
    case irq = 17
    case svc = 19
    case abt = 21
    case und = 23
    case mon = 29
    case hyp = 31
}

/// From LLVM docs: The values here come from B9.2.3 of the ARM ARM, where bits 4-0 are SysM field and bit 5 is R.
public enum ArmBankedregSpsr: UInt32, Sendable {
    case fiq = 46
    case irq = 48
    case svc = 50
    case abt = 52
    case und = 54
    case mon = 60
    case hyp = 62
}

/// Enums corresponding to ARM condition codes The CondCodes constants map directly to the 4-bit encoding of the condition field for predicated instructions.
public enum ArmCc: UInt32, Sendable {
    /// Equal Equal
    case eq = 0
    /// Not equal Not equal, or unordered
    case ne = 1
    /// Carry set >, ==, or unordered
    case hs = 2
    /// Carry clear Less than
    case lo = 3
    /// Minus, negative Less than
    case mi = 4
    /// Plus, positive or zero >, ==, or unordered
    case pl = 5
    /// Overflow Unordered
    case vs = 6
    /// No overflow Not unordered
    case vc = 7
    /// Unsigned higher Greater than, or unordered
    case hi = 8
    /// Unsigned lower or same Less than or equal
    case ls = 9
    /// Greater than or equal Greater than or equal
    case ge = 10
    /// Less than Less than, or unordered
    case lt = 11
    /// Greater than Greater than
    case gt = 12
    /// Less than or equal <, ==, or unordered
    case le = 13
    /// Always (unconditional) Always (unconditional)
    case al = 14
    /// Undefined
    case undef = 15
    /// Invalid
    case invalid = 16
}

/// Operand type for SETEND instruction
public struct ArmCpsflag: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let invalid: ArmCpsflag = []
    public static let f = ArmCpsflag(rawValue: 1)
    public static let i = ArmCpsflag(rawValue: 2)
    public static let a = ArmCpsflag(rawValue: 4)
    /// no flag
    public static let none = ArmCpsflag(rawValue: 16)
}

public enum ArmCpsmode: UInt32, Sendable {
    case invalid = 0
    case ie = 2
    case id = 3
}

/// Group of ARM instructions
public enum ArmFeature: UInt32, Sendable {
    case hasv4t = 128
    case hasv5t = 129
    case hasv5te = 130
    case hasv6 = 131
    case hasv6m = 132
    case hasv8mbaseline = 133
    case hasv8mmainline = 134
    case hasmveint = 136
    case hasmvefloat = 137
    case hascde = 138
    case hasfpregs = 139
    case hasfpregs16 = 140
    case hasnofpregs16 = 141
    case hasfpregs64 = 142
    case hasv6t2 = 144
    case hasv6k = 145
    case hasv7 = 146
    case hasv8 = 147
    case prev8 = 148
    case hasvfp2 = 156
    case hasvfp3 = 157
    case hasvfp4 = 158
    case hasdpvfp = 159
    case hasfparmv8 = 160
    case hasneon = 161
    case hassha2 = 162
    case hasaes = 163
    case hascrypto = 164
    case hasdotprod = 165
    case hascrc = 166
    case hasras = 167
    case haslob = 168
    case haspacbti = 169
    case hasfp16 = 170
    case hasfullfp16 = 171
    case hasfp16fml = 172
    case hasbf16 = 173
    case hasmatmulint8 = 174
    case hasdivideinthumb = 175
    case hasdivideinarm = 176
    case hasdsp = 177
    case hasdb = 178
    case hasdfb = 179
    case hasv7clrex = 180
    case hasacquirerelease = 181
    case hasmp = 182
    case hasvirtualization = 183
    case hastrustzone = 184
    case has8msecext = 185
    case isthumb = 186
    case isthumb2 = 187
    case ismclass = 188
    case isnotmclass = 189
    case isarm = 190
    case usenacltrap = 191
    case usenegativeimmediates = 192
    case hassb = 193
    case hasclrbhb = 194
}

/// Group of ARM instructions
public enum ArmFeatureHasfpregsv8: UInt32, Sendable {
    case _1m = 143
}

/// Group of ARM instructions
public enum ArmFeatureHasv8: UInt32, Sendable {
    case _1mmainline = 135
    case _1a = 149
    case _2a = 150
    case _3a = 151
    case _4a = 152
    case _5a = 153
    case _6a = 154
    case _7a = 155
}

public struct ArmFieldCpsr: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    /// CPSR* field flags can be OR combined
    public static let c = ArmFieldCpsr(rawValue: 16)
    public static let x = ArmFieldCpsr(rawValue: 32)
    public static let s = ArmFieldCpsr(rawValue: 64)
    public static let f = ArmFieldCpsr(rawValue: 128)
}

public struct ArmFieldSpsr: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    /// SPSR* field flags can be OR combined
    public static let c = ArmFieldSpsr(rawValue: 1)
    public static let x = ArmFieldSpsr(rawValue: 2)
    public static let s = ArmFieldSpsr(rawValue: 4)
    public static let f = ArmFieldSpsr(rawValue: 8)
}

/// Group of ARM instructions
public enum ArmGrp: UInt8, Sendable {
    /// = CS_GRP_INVALID
    case invalid = 0
    /// = CS_GRP_JUMP
    case jump = 1
    /// = CS_GRP_CALL
    case call = 2
    /// = CS_GRP_RET
    case ret = 3
    /// = CS_GRP_INT
    case int = 4
    /// = CS_GRP_PRIVILEGE
    case privilege = 6
    /// = CS_GRP_BRANCH_RELATIVE
    case branchRelative = 7
    case ending = 195
}

/// ARM instruction
public enum ArmIns: UInt32, Sendable {
    case invalid = 0
    case asr = 1
    case it = 2
    case ldrbt = 3
    case ldr = 4
    case ldrht = 5
    case ldrsbt = 6
    case ldrsht = 7
    case ldrt = 8
    case lsl = 9
    case lsr = 10
    case ror = 11
    case rrx = 12
    case strbt = 13
    case strt = 14
    case vld1 = 15
    case vld2 = 16
    case vld3 = 17
    case vld4 = 18
    case vst1 = 19
    case vst2 = 20
    case vst3 = 21
    case vst4 = 22
    case ldrb = 23
    case ldrh = 24
    case ldrsb = 25
    case ldrsh = 26
    case movs = 27
    case mov = 28
    case strb = 29
    case strh = 30
    case str = 31
    case adc = 32
    case add = 33
    case adr = 34
    case aesd = 35
    case aese = 36
    case aesimc = 37
    case aesmc = 38
    case and = 39
    case vdot = 40
    case vcvt = 41
    case vcvtb = 42
    case vcvtt = 43
    case bfc = 44
    case bfi = 45
    case bic = 46
    case bkpt = 47
    case bl = 48
    case blx = 49
    case bx = 50
    case bxj = 51
    case b = 52
    case cx1 = 53
    case cx1a = 54
    case cx1d = 55
    case cx1da = 56
    case cx2 = 57
    case cx2a = 58
    case cx2d = 59
    case cx2da = 60
    case cx3 = 61
    case cx3a = 62
    case cx3d = 63
    case cx3da = 64
    case vcx1a = 65
    case vcx1 = 66
    case vcx2a = 67
    case vcx2 = 68
    case vcx3a = 69
    case vcx3 = 70
    case cdp = 71
    case cdp2 = 72
    case clrex = 73
    case clz = 74
    case cmn = 75
    case cmp = 76
    case cps = 77
    case crc32b = 78
    case crc32cb = 79
    case crc32ch = 80
    case crc32cw = 81
    case crc32h = 82
    case crc32w = 83
    case dbg = 84
    case dmb = 85
    case dsb = 86
    case eor = 87
    case eret = 88
    case vmov = 89
    case fldmdbx = 90
    case fldmiax = 91
    case vmrs = 92
    case fstmdbx = 93
    case fstmiax = 94
    case hint = 95
    case hlt = 96
    case hvc = 97
    case isb = 98
    case lda = 99
    case ldab = 100
    case ldaex = 101
    case ldaexb = 102
    case ldaexd = 103
    case ldaexh = 104
    case ldah = 105
    case ldc2l = 106
    case ldc2 = 107
    case ldcl = 108
    case ldc = 109
    case ldmda = 110
    case ldmdb = 111
    case ldm = 112
    case ldmib = 113
    case ldrd = 114
    case ldrex = 115
    case ldrexb = 116
    case ldrexd = 117
    case ldrexh = 118
    case mcr = 119
    case mcr2 = 120
    case mcrr = 121
    case mcrr2 = 122
    case mla = 123
    case mls = 124
    case movt = 125
    case movw = 126
    case mrc = 127
    case mrc2 = 128
    case mrrc = 129
    case mrrc2 = 130
    case mrs = 131
    case msr = 132
    case mul = 133
    case asrl = 134
    case dlstp = 135
    case lctp = 136
    case letp = 137
    case lsll = 138
    case lsrl = 139
    case sqrshr = 140
    case sqrshrl = 141
    case sqshl = 142
    case sqshll = 143
    case srshr = 144
    case srshrl = 145
    case uqrshl = 146
    case uqrshll = 147
    case uqshl = 148
    case uqshll = 149
    case urshr = 150
    case urshrl = 151
    case vabav = 152
    case vabd = 153
    case vabs = 154
    case vadc = 155
    case vadci = 156
    case vaddlva = 157
    case vaddlv = 158
    case vaddva = 159
    case vaddv = 160
    case vadd = 161
    case vand = 162
    case vbic = 163
    case vbrsr = 164
    case vcadd = 165
    case vcls = 166
    case vclz = 167
    case vcmla = 168
    case vcmp = 169
    case vcmul = 170
    case vctp = 171
    case vcvta = 172
    case vcvtm = 173
    case vcvtn = 174
    case vcvtp = 175
    case vddup = 176
    case vdup = 177
    case vdwdup = 178
    case veor = 179
    case vfmas = 180
    case vfma = 181
    case vfms = 182
    case vhadd = 183
    case vhcadd = 184
    case vhsub = 185
    case vidup = 186
    case viwdup = 187
    case vld20 = 188
    case vld21 = 189
    case vld40 = 190
    case vld41 = 191
    case vld42 = 192
    case vld43 = 193
    case vldrb = 194
    case vldrd = 195
    case vldrh = 196
    case vldrw = 197
    case vmaxav = 198
    case vmaxa = 199
    case vmaxnmav = 200
    case vmaxnma = 201
    case vmaxnmv = 202
    case vmaxnm = 203
    case vmaxv = 204
    case vmax = 205
    case vminav = 206
    case vmina = 207
    case vminnmav = 208
    case vminnma = 209
    case vminnmv = 210
    case vminnm = 211
    case vminv = 212
    case vmin = 213
    case vmladava = 214
    case vmladavax = 215
    case vmladav = 216
    case vmladavx = 217
    case vmlaldava = 218
    case vmlaldavax = 219
    case vmlaldav = 220
    case vmlaldavx = 221
    case vmlas = 222
    case vmla = 223
    case vmlsdava = 224
    case vmlsdavax = 225
    case vmlsdav = 226
    case vmlsdavx = 227
    case vmlsldava = 228
    case vmlsldavax = 229
    case vmlsldav = 230
    case vmlsldavx = 231
    case vmovlb = 232
    case vmovlt = 233
    case vmovnb = 234
    case vmovnt = 235
    case vmulh = 236
    case vmullb = 237
    case vmullt = 238
    case vmul = 239
    case vmvn = 240
    case vneg = 241
    case vorn = 242
    case vorr = 243
    case vpnot = 244
    case vpsel = 245
    case vpst = 246
    case vpt = 247
    case vqabs = 248
    case vqadd = 249
    case vqdmladhx = 250
    case vqdmladh = 251
    case vqdmlah = 252
    case vqdmlash = 253
    case vqdmlsdhx = 254
    case vqdmlsdh = 255
    case vqdmulh = 256
    case vqdmullb = 257
    case vqdmullt = 258
    case vqmovnb = 259
    case vqmovnt = 260
    case vqmovunb = 261
    case vqmovunt = 262
    case vqneg = 263
    case vqrdmladhx = 264
    case vqrdmladh = 265
    case vqrdmlah = 266
    case vqrdmlash = 267
    case vqrdmlsdhx = 268
    case vqrdmlsdh = 269
    case vqrdmulh = 270
    case vqrshl = 271
    case vqrshrnb = 272
    case vqrshrnt = 273
    case vqrshrunb = 274
    case vqrshrunt = 275
    case vqshlu = 276
    case vqshl = 277
    case vqshrnb = 278
    case vqshrnt = 279
    case vqshrunb = 280
    case vqshrunt = 281
    case vqsub = 282
    case vrev16 = 283
    case vrev32 = 284
    case vrev64 = 285
    case vrhadd = 286
    case vrinta = 287
    case vrintm = 288
    case vrintn = 289
    case vrintp = 290
    case vrintx = 291
    case vrintz = 292
    case vrmlaldavha = 293
    case vrmlaldavhax = 294
    case vrmlaldavh = 295
    case vrmlaldavhx = 296
    case vrmlsldavha = 297
    case vrmlsldavhax = 298
    case vrmlsldavh = 299
    case vrmlsldavhx = 300
    case vrmulh = 301
    case vrshl = 302
    case vrshrnb = 303
    case vrshrnt = 304
    case vrshr = 305
    case vsbc = 306
    case vsbci = 307
    case vshlc = 308
    case vshllb = 309
    case vshllt = 310
    case vshl = 311
    case vshrnb = 312
    case vshrnt = 313
    case vshr = 314
    case vsli = 315
    case vsri = 316
    case vst20 = 317
    case vst21 = 318
    case vst40 = 319
    case vst41 = 320
    case vst42 = 321
    case vst43 = 322
    case vstrb = 323
    case vstrd = 324
    case vstrh = 325
    case vstrw = 326
    case vsub = 327
    case wlstp = 328
    case mvn = 329
    case orr = 330
    case pkhbt = 331
    case pkhtb = 332
    case pldw = 333
    case pld = 334
    case pli = 335
    case qadd = 336
    case qadd16 = 337
    case qadd8 = 338
    case qasx = 339
    case qdadd = 340
    case qdsub = 341
    case qsax = 342
    case qsub = 343
    case qsub16 = 344
    case qsub8 = 345
    case rbit = 346
    case rev = 347
    case rev16 = 348
    case revsh = 349
    case rfeda = 350
    case rfedb = 351
    case rfeia = 352
    case rfeib = 353
    case rsb = 354
    case rsc = 355
    case sadd16 = 356
    case sadd8 = 357
    case sasx = 358
    case sb = 359
    case sbc = 360
    case sbfx = 361
    case sdiv = 362
    case sel = 363
    case setend = 364
    case setpan = 365
    case sha1c = 366
    case sha1h = 367
    case sha1m = 368
    case sha1p = 369
    case sha1su0 = 370
    case sha1su1 = 371
    case sha256h = 372
    case sha256h2 = 373
    case sha256su0 = 374
    case sha256su1 = 375
    case shadd16 = 376
    case shadd8 = 377
    case shasx = 378
    case shsax = 379
    case shsub16 = 380
    case shsub8 = 381
    case smc = 382
    case smlabb = 383
    case smlabt = 384
    case smlad = 385
    case smladx = 386
    case smlal = 387
    case smlalbb = 388
    case smlalbt = 389
    case smlald = 390
    case smlaldx = 391
    case smlaltb = 392
    case smlaltt = 393
    case smlatb = 394
    case smlatt = 395
    case smlawb = 396
    case smlawt = 397
    case smlsd = 398
    case smlsdx = 399
    case smlsld = 400
    case smlsldx = 401
    case smmla = 402
    case smmlar = 403
    case smmls = 404
    case smmlsr = 405
    case smmul = 406
    case smmulr = 407
    case smuad = 408
    case smuadx = 409
    case smulbb = 410
    case smulbt = 411
    case smull = 412
    case smultb = 413
    case smultt = 414
    case smulwb = 415
    case smulwt = 416
    case smusd = 417
    case smusdx = 418
    case srsda = 419
    case srsdb = 420
    case srsia = 421
    case srsib = 422
    case ssat = 423
    case ssat16 = 424
    case ssax = 425
    case ssub16 = 426
    case ssub8 = 427
    case stc2l = 428
    case stc2 = 429
    case stcl = 430
    case stc = 431
    case stl = 432
    case stlb = 433
    case stlex = 434
    case stlexb = 435
    case stlexd = 436
    case stlexh = 437
    case stlh = 438
    case stmda = 439
    case stmdb = 440
    case stm = 441
    case stmib = 442
    case strd = 443
    case strex = 444
    case strexb = 445
    case strexd = 446
    case strexh = 447
    case strht = 448
    case sub = 449
    case svc = 450
    case swp = 451
    case swpb = 452
    case sxtab = 453
    case sxtab16 = 454
    case sxtah = 455
    case sxtb = 456
    case sxtb16 = 457
    case sxth = 458
    case teq = 459
    case trap = 460
    case tsb = 461
    case tst = 462
    case uadd16 = 463
    case uadd8 = 464
    case uasx = 465
    case ubfx = 466
    case udf = 467
    case udiv = 468
    case uhadd16 = 469
    case uhadd8 = 470
    case uhasx = 471
    case uhsax = 472
    case uhsub16 = 473
    case uhsub8 = 474
    case umaal = 475
    case umlal = 476
    case umull = 477
    case uqadd16 = 478
    case uqadd8 = 479
    case uqasx = 480
    case uqsax = 481
    case uqsub16 = 482
    case uqsub8 = 483
    case usad8 = 484
    case usada8 = 485
    case usat = 486
    case usat16 = 487
    case usax = 488
    case usub16 = 489
    case usub8 = 490
    case uxtab = 491
    case uxtab16 = 492
    case uxtah = 493
    case uxtb = 494
    case uxtb16 = 495
    case uxth = 496
    case vabal = 497
    case vaba = 498
    case vabdl = 499
    case vacge = 500
    case vacgt = 501
    case vaddhn = 502
    case vaddl = 503
    case vaddw = 504
    case vfmab = 505
    case vfmat = 506
    case vbif = 507
    case vbit = 508
    case vbsl = 509
    case vceq = 510
    case vcge = 511
    case vcgt = 512
    case vcle = 513
    case vclt = 514
    case vcmpe = 515
    case vcnt = 516
    case vdiv = 517
    case vext = 518
    case vfmal = 519
    case vfmsl = 520
    case vfnma = 521
    case vfnms = 522
    case vins = 523
    case vjcvt = 524
    case vldmdb = 525
    case vldmia = 526
    case vldr = 527
    case vlldm = 528
    case vlstm = 529
    case vmlal = 530
    case vmls = 531
    case vmlsl = 532
    case vmmla = 533
    case vmovx = 534
    case vmovl = 535
    case vmovn = 536
    case vmsr = 537
    case vmull = 538
    case vnmla = 539
    case vnmls = 540
    case vnmul = 541
    case vpadal = 542
    case vpaddl = 543
    case vpadd = 544
    case vpmax = 545
    case vpmin = 546
    case vqdmlal = 547
    case vqdmlsl = 548
    case vqdmull = 549
    case vqmovun = 550
    case vqmovn = 551
    case vqrdmlsh = 552
    case vqrshrn = 553
    case vqrshrun = 554
    case vqshrn = 555
    case vqshrun = 556
    case vraddhn = 557
    case vrecpe = 558
    case vrecps = 559
    case vrintr = 560
    case vrshrn = 561
    case vrsqrte = 562
    case vrsqrts = 563
    case vrsra = 564
    case vrsubhn = 565
    case vscclrm = 566
    case vsdot = 567
    case vseleq = 568
    case vselge = 569
    case vselgt = 570
    case vselvs = 571
    case vshll = 572
    case vshrn = 573
    case vsmmla = 574
    case vsqrt = 575
    case vsra = 576
    case vstmdb = 577
    case vstmia = 578
    case vstr = 579
    case vsubhn = 580
    case vsubl = 581
    case vsubw = 582
    case vsudot = 583
    case vswp = 584
    case vtbl = 585
    case vtbx = 586
    case vcvtr = 587
    case vtrn = 588
    case vtst = 589
    case vudot = 590
    case vummla = 591
    case vusdot = 592
    case vusmmla = 593
    case vuzp = 594
    case vzip = 595
    case addw = 596
    case aut = 597
    case autg = 598
    case bfl = 599
    case bflx = 600
    case bf = 601
    case bfcsel = 602
    case bfx = 603
    case bti = 604
    case bxaut = 605
    case clrm = 606
    case csel = 607
    case csinc = 608
    case csinv = 609
    case csneg = 610
    case dcps1 = 611
    case dcps2 = 612
    case dcps3 = 613
    case dls = 614
    case le = 615
    case orn = 616
    case pac = 617
    case pacbti = 618
    case pacg = 619
    case sg = 620
    case subs = 621
    case subw = 622
    case tbb = 623
    case tbh = 624
    case tt = 625
    case tta = 626
    case ttat = 627
    case ttt = 628
    case wls = 629
    case blxns = 630
    case bxns = 631
    case cbnz = 632
    case cbz = 633
    case pop = 634
    case push = 635
    case brkdiv0 = 636
    /// <-- mark the end of the list of instructions
    case ending = 637
    case aliasBegin = 638
    /// Real instr.: ARM_MVE_VORR
    case aliasVmov = 639
    /// Real instr.: ARM_HINT
    case aliasNop = 640
    /// Real instr.: ARM_HINT
    case aliasYield = 641
    /// Real instr.: ARM_HINT
    case aliasWfe = 642
    /// Real instr.: ARM_HINT
    case aliasWfi = 643
    /// Real instr.: ARM_HINT
    case aliasSev = 644
    /// Real instr.: ARM_HINT
    case aliasSevl = 645
    /// Real instr.: ARM_HINT
    case aliasEsb = 646
    /// Real instr.: ARM_HINT
    case aliasCsdb = 647
    /// Real instr.: ARM_HINT
    case aliasClrbhb = 648
    /// Real instr.: ARM_t2HINT
    case aliasPacbti = 649
    /// Real instr.: ARM_t2HINT
    case aliasBti = 650
    /// Real instr.: ARM_t2HINT
    case aliasPac = 651
    /// Real instr.: ARM_t2HINT
    case aliasAut = 652
    /// Real instr.: ARM_t2DSB
    case aliasSsbb = 653
    /// Real instr.: ARM_t2DSB
    case aliasPssbb = 654
    /// Real instr.: ARM_t2DSB
    case aliasDfb = 655
    /// Real instr.: ARM_t2CSINV
    case aliasCsetm = 656
    /// Real instr.: ARM_t2CSINC
    case aliasCset = 657
    /// Real instr.: ARM_t2CSINC
    case aliasCinc = 658
    /// Real instr.: ARM_t2CSINV
    case aliasCinv = 659
    /// Real instr.: ARM_t2CSNEG
    case aliasCneg = 660
    /// Real instr.: ARM_MVE_VMLADAVs8
    case aliasVmlav = 661
    /// Real instr.: ARM_MVE_VMLADAVas8
    case aliasVmlava = 662
    /// Real instr.: ARM_MVE_VRMLALDAVHs32
    case aliasVrmlalvh = 663
    /// Real instr.: ARM_MVE_VRMLALDAVHas32
    case aliasVrmlalvha = 664
    /// Real instr.: ARM_MVE_VMLALDAVs16
    case aliasVmlalv = 665
    /// Real instr.: ARM_MVE_VMLALDAVas16
    case aliasVmlalva = 666
    /// Real instr.: ARM_MVE_VBIC
    case aliasVbic = 667
    /// Real instr.: ARM_MVE_VEOR
    case aliasVeor = 668
    /// Real instr.: ARM_MVE_VORN
    case aliasVorn = 669
    /// Real instr.: ARM_MVE_VORR
    case aliasVorr = 670
    /// Real instr.: ARM_MVE_VAND
    case aliasVand = 671
    /// Real instr.: ARM_MVE_VPSEL
    case aliasVpsel = 672
    /// Real instr.: ARM_t2SUBS_PC_LR
    case aliasEret = 673
    /// Hardcoded in LLVM printer
    case aliasAsr = 674
    case aliasLsl = 675
    case aliasLsr = 676
    case aliasRor = 677
    case aliasRrx = 678
    case aliasUxtw = 679
    case aliasLdm = 680
    case aliasPop = 681
    case aliasPush = 682
    case aliasPopw = 683
    case aliasPushw = 684
    case aliasVpop = 685
    case aliasVpush = 686
    case aliasEnd = 687
}

/// The memory barrier constants map directly to the 4-bit encoding of the option field for Memory Barrier operations.
public enum ArmMb: UInt32, Sendable {
    case oshld = 1
    case oshst = 2
    case osh = 3
    case nshld = 5
    case nshst = 6
    case nsh = 7
    case ishld = 9
    case ishst = 10
    case ish = 11
    case ld = 13
    case st = 14
    case sy = 15
}

/// The memory barrier constants map directly to the 4-bit encoding of the option field for Memory Barrier operations.
public enum ArmMbReserved: UInt32, Sendable {
    case _0 = 0
    case _4 = 4
    case _8 = 8
    case _12 = 12
}

public enum ArmMclasssysreg: UInt32, Sendable {
    case apsrG = 1024
    case iapsrG = 1025
    case eapsrG = 1026
    case xpsrG = 1027
    case apsr = 2048
    public static let apsrNzcvq: ArmMclasssysreg = .apsr
    case iapsr = 2049
    public static let iapsrNzcvq: ArmMclasssysreg = .iapsr
    case eapsr = 2050
    public static let eapsrNzcvq: ArmMclasssysreg = .eapsr
    case xpsr = 2051
    public static let xpsrNzcvq: ArmMclasssysreg = .xpsr
    case ipsr = 2053
    case epsr = 2054
    case iepsr = 2055
    case msp = 2056
    case psp = 2057
    case msplim = 2058
    case psplim = 2059
    case primask = 2064
    case basepri = 2065
    case basepriMax = 2066
    case faultmask = 2067
    case control = 2068
    case pacKeyP0 = 2080
    case pacKeyP1 = 2081
    case pacKeyP2 = 2082
    case pacKeyP3 = 2083
    case pacKeyU0 = 2084
    case pacKeyU1 = 2085
    case pacKeyU2 = 2086
    case pacKeyU3 = 2087
    case mspNs = 2184
    case pspNs = 2185
    case msplimNs = 2186
    case psplimNs = 2187
    case primaskNs = 2192
    case basepriNs = 2193
    case faultmaskNs = 2195
    case controlNs = 2196
    case spNs = 2200
    case pacKeyP0Ns = 2208
    case pacKeyP1Ns = 2209
    case pacKeyP2Ns = 2210
    case pacKeyP3Ns = 2211
    case pacKeyU0Ns = 2212
    case pacKeyU1Ns = 2213
    case pacKeyU2Ns = 2214
    case pacKeyU3Ns = 2215
    case apsrNzcvqg = 3072
    case iapsrNzcvqg = 3073
    case eapsrNzcvqg = 3074
    case xpsrNzcvqg = 3075
}

/// Operand type for instruction's operands
public enum ArmOp: UInt32, Sendable {
    /// Invalid
    case invalid = 0
    /// Register operand
    case reg = 1
    /// Immediate operand
    case imm = 2
    /// Floating-Point operand
    case fp = 3
    /// Predicate
    case pred = 4
    /// C-Immediate (coprocessor registers)
    case cimm = 16
    /// P-Immediate (coprocessor registers)
    case pimm = 17
    /// operand for SETEND instruction
    case setend = 18
    /// MSR/MRS special register operand
    case sysreg = 19
    /// Banked register operand
    case bankedreg = 20
    /// Collection of SPSR bits
    case spsr = 21
    /// Collection of CPSR bits
    case cpsr = 22
    /// Raw SYSm field
    case sysm = 23
    /// Vector predicate. Leaves inactive lanes of output vector register unchanged.
    case vpredR = 24
    /// Vector predicate. Don't preserved inactive lanes of output register.
    case vpredN = 25
    /// Memory operand
    case mem = 128
}

/// ARM registers
public enum ArmReg: UInt16, Sendable {
    case invalid = 0
    case apsr = 1
    case apsrNzcv = 2
    case cpsr = 3
    case fpcxtns = 4
    case fpcxts = 5
    case fpexc = 6
    case fpinst = 7
    case fpscr = 8
    case fpscrNzcv = 9
    case fpscrNzcvqc = 10
    case fpsid = 11
    case itstate = 12
    case lr = 13
    public static let r14: ArmReg = .lr
    case pc = 14
    public static let r15: ArmReg = .pc
    case raAuthCode = 15
    case sp = 16
    /// alias registers
    public static let r13: ArmReg = .sp
    case spsr = 17
    case vpr = 18
    case zr = 19
    case d0 = 20
    case d1 = 21
    case d2 = 22
    case d3 = 23
    case d4 = 24
    case d5 = 25
    case d6 = 26
    case d7 = 27
    case d8 = 28
    case d9 = 29
    case d10 = 30
    case d11 = 31
    case d12 = 32
    case d13 = 33
    case d14 = 34
    case d15 = 35
    case d16 = 36
    case d17 = 37
    case d18 = 38
    case d19 = 39
    case d20 = 40
    case d21 = 41
    case d22 = 42
    case d23 = 43
    case d24 = 44
    case d25 = 45
    case d26 = 46
    case d27 = 47
    case d28 = 48
    case d29 = 49
    case d30 = 50
    case d31 = 51
    case fpinst2 = 52
    case mvfr0 = 53
    case mvfr1 = 54
    case mvfr2 = 55
    case p0 = 56
    case q0 = 57
    case q1 = 58
    case q2 = 59
    case q3 = 60
    case q4 = 61
    case q5 = 62
    case q6 = 63
    case q7 = 64
    case q8 = 65
    case q9 = 66
    case q10 = 67
    case q11 = 68
    case q12 = 69
    case q13 = 70
    case q14 = 71
    case q15 = 72
    case r0 = 73
    case r1 = 74
    case r2 = 75
    case r3 = 76
    case r4 = 77
    case r5 = 78
    case r6 = 79
    case r7 = 80
    case r8 = 81
    case r9 = 82
    public static let sb: ArmReg = .r9
    case r10 = 83
    public static let sl: ArmReg = .r10
    case r11 = 84
    public static let fp: ArmReg = .r11
    case r12 = 85
    public static let ip: ArmReg = .r12
    case s0 = 86
    case s1 = 87
    case s2 = 88
    case s3 = 89
    case s4 = 90
    case s5 = 91
    case s6 = 92
    case s7 = 93
    case s8 = 94
    case s9 = 95
    case s10 = 96
    case s11 = 97
    case s12 = 98
    case s13 = 99
    case s14 = 100
    case s15 = 101
    case s16 = 102
    case s17 = 103
    case s18 = 104
    case s19 = 105
    case s20 = 106
    case s21 = 107
    case s22 = 108
    case s23 = 109
    case s24 = 110
    case s25 = 111
    case s26 = 112
    case s27 = 113
    case s28 = 114
    case s29 = 115
    case s30 = 116
    case s31 = 117
    case d0D2 = 118
    case d1D3 = 119
    case d2D4 = 120
    case d3D5 = 121
    case d4D6 = 122
    case d5D7 = 123
    case d6D8 = 124
    case d7D9 = 125
    case d8D10 = 126
    case d9D11 = 127
    case d10D12 = 128
    case d11D13 = 129
    case d12D14 = 130
    case d13D15 = 131
    case d14D16 = 132
    case d15D17 = 133
    case d16D18 = 134
    case d17D19 = 135
    case d18D20 = 136
    case d19D21 = 137
    case d20D22 = 138
    case d21D23 = 139
    case d22D24 = 140
    case d23D25 = 141
    case d24D26 = 142
    case d25D27 = 143
    case d26D28 = 144
    case d27D29 = 145
    case d28D30 = 146
    case d29D31 = 147
    case q0Q1 = 148
    case q1Q2 = 149
    case q2Q3 = 150
    case q3Q4 = 151
    case q4Q5 = 152
    case q5Q6 = 153
    case q6Q7 = 154
    case q7Q8 = 155
    case q8Q9 = 156
    case q9Q10 = 157
    case q10Q11 = 158
    case q11Q12 = 159
    case q12Q13 = 160
    case q13Q14 = 161
    case q14Q15 = 162
    case q0Q1Q2Q3 = 163
    case q1Q2Q3Q4 = 164
    case q2Q3Q4Q5 = 165
    case q3Q4Q5Q6 = 166
    case q4Q5Q6Q7 = 167
    case q5Q6Q7Q8 = 168
    case q6Q7Q8Q9 = 169
    case q7Q8Q9Q10 = 170
    case q8Q9Q10Q11 = 171
    case q9Q10Q11Q12 = 172
    case q10Q11Q12Q13 = 173
    case q11Q12Q13Q14 = 174
    case q12Q13Q14Q15 = 175
    case r0R1 = 176
    case r2R3 = 177
    case r4R5 = 178
    case r6R7 = 179
    case r8R9 = 180
    case r10R11 = 181
    case r12Sp = 182
    case d0D1D2 = 183
    case d1D2D3 = 184
    case d2D3D4 = 185
    case d3D4D5 = 186
    case d4D5D6 = 187
    case d5D6D7 = 188
    case d6D7D8 = 189
    case d7D8D9 = 190
    case d8D9D10 = 191
    case d9D10D11 = 192
    case d10D11D12 = 193
    case d11D12D13 = 194
    case d12D13D14 = 195
    case d13D14D15 = 196
    case d14D15D16 = 197
    case d15D16D17 = 198
    case d16D17D18 = 199
    case d17D18D19 = 200
    case d18D19D20 = 201
    case d19D20D21 = 202
    case d20D21D22 = 203
    case d21D22D23 = 204
    case d22D23D24 = 205
    case d23D24D25 = 206
    case d24D25D26 = 207
    case d25D26D27 = 208
    case d26D27D28 = 209
    case d27D28D29 = 210
    case d28D29D30 = 211
    case d29D30D31 = 212
    case d0D2D4 = 213
    case d1D3D5 = 214
    case d2D4D6 = 215
    case d3D5D7 = 216
    case d4D6D8 = 217
    case d5D7D9 = 218
    case d6D8D10 = 219
    case d7D9D11 = 220
    case d8D10D12 = 221
    case d9D11D13 = 222
    case d10D12D14 = 223
    case d11D13D15 = 224
    case d12D14D16 = 225
    case d13D15D17 = 226
    case d14D16D18 = 227
    case d15D17D19 = 228
    case d16D18D20 = 229
    case d17D19D21 = 230
    case d18D20D22 = 231
    case d19D21D23 = 232
    case d20D22D24 = 233
    case d21D23D25 = 234
    case d22D24D26 = 235
    case d23D25D27 = 236
    case d24D26D28 = 237
    case d25D27D29 = 238
    case d26D28D30 = 239
    case d27D29D31 = 240
    case d0D2D4D6 = 241
    case d1D3D5D7 = 242
    case d2D4D6D8 = 243
    case d3D5D7D9 = 244
    case d4D6D8D10 = 245
    case d5D7D9D11 = 246
    case d6D8D10D12 = 247
    case d7D9D11D13 = 248
    case d8D10D12D14 = 249
    case d9D11D13D15 = 250
    case d10D12D14D16 = 251
    case d11D13D15D17 = 252
    case d12D14D16D18 = 253
    case d13D15D17D19 = 254
    case d14D16D18D20 = 255
    case d15D17D19D21 = 256
    case d16D18D20D22 = 257
    case d17D19D21D23 = 258
    case d18D20D22D24 = 259
    case d19D21D23D25 = 260
    case d20D22D24D26 = 261
    case d21D23D25D27 = 262
    case d22D24D26D28 = 263
    case d23D25D27D29 = 264
    case d24D26D28D30 = 265
    case d25D27D29D31 = 266
    case d1D2 = 267
    case d3D4 = 268
    case d5D6 = 269
    case d7D8 = 270
    case d9D10 = 271
    case d11D12 = 272
    case d13D14 = 273
    case d15D16 = 274
    case d17D18 = 275
    case d19D20 = 276
    case d21D22 = 277
    case d23D24 = 278
    case d25D26 = 279
    case d27D28 = 280
    case d29D30 = 281
    case d1D2D3D4 = 282
    case d3D4D5D6 = 283
    case d5D6D7D8 = 284
    case d7D8D9D10 = 285
    case d9D10D11D12 = 286
    case d11D12D13D14 = 287
    case d13D14D15D16 = 288
    case d15D16D17D18 = 289
    case d17D18D19D20 = 290
    case d19D20D21D22 = 291
    case d21D22D23D24 = 292
    case d23D24D25D26 = 293
    case d25D26D27D28 = 294
    case d27D28D29D30 = 295
    /// 296
    case ending = 296
}

/// Operand type for SETEND instruction
public enum ArmSetend: UInt32, Sendable {
    /// Uninitialized.
    case invalid = 0
    /// BE operand.
    case be = 1
    /// LE operand
    case le = 2
}

/// ARM shift type
public enum ArmSft: UInt32, Sendable {
    case invalid = 0
    case asr = 1
    case lsl = 2
    case lsr = 3
    case ror = 4
    case rrx = 5
    case uxtw = 6
    /// Added by Capstone to signal that the shift amount is stored in a register. shift.val should be interpreted as register id.
    case reg = 7
    case asrReg = 8
    case lslReg = 9
    case lsrReg = 10
    case rorReg = 11
}

public enum ArmVcc: UInt32, Sendable {
    case none = 0
    case then = 1
    case `else` = 2
}

/// Data type for elements of vector instructions.
public enum ArmVectordata: UInt32, Sendable {
    case invalid = 0
    /// Integer type
    case i8 = 1
    case i16 = 2
    case i32 = 3
    case i64 = 4
    /// Signed integer type
    case s8 = 5
    case s16 = 6
    case s32 = 7
    case s64 = 8
    /// Unsigned integer type
    case u8 = 9
    case u16 = 10
    case u32 = 11
    case u64 = 12
    /// Data type for VMUL/VMULL
    case p8 = 13
    case p16 = 14
    /// Floating type
    case f16 = 15
    case f32 = 16
    case f64 = 17
    /// f16.f64
    case f16f64 = 18
    /// f64.f16
    case f64f16 = 19
    /// f32.f16
    case f32f16 = 20
    /// f32.f16
    case f16f32 = 21
    /// f64.f32
    case f64f32 = 22
    /// f32.f64
    case f32f64 = 23
    /// s32.f32
    case s32f32 = 24
    /// u32.f32
    case u32f32 = 25
    /// f32.s32
    case f32s32 = 26
    /// f32.u32
    case f32u32 = 27
    /// f64.s16
    case f64s16 = 28
    /// f32.s16
    case f32s16 = 29
    /// f64.s32
    case f64s32 = 30
    /// s16.f64
    case s16f64 = 31
    /// s16.f64
    case s16f32 = 32
    /// s32.f64
    case s32f64 = 33
    /// u16.f64
    case u16f64 = 34
    /// u16.f32
    case u16f32 = 35
    /// u32.f64
    case u32f64 = 36
    /// f64.u16
    case f64u16 = 37
    /// f32.u16
    case f32u16 = 38
    /// f64.u32
    case f64u32 = 39
    /// f16.u16
    case f16u16 = 40
    /// u16.f16
    case u16f16 = 41
    /// f16.u32
    case f16u32 = 42
    /// u32.f16
    case u32f16 = 43
    case f16s16 = 44
    case s16f16 = 45
    case f16s32 = 46
    case s32f16 = 47
}

#endif
