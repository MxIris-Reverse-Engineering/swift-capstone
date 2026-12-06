# 与 otool 整镜像对拍

> 来源：MachOSwiftSection 的提案「函数清单与带注解的反汇编」第 1 步。那份提案要把 Capstone 的反汇编文本交给 agent 当地面真值读，所以解码器本身先要和标准答案逐条比过一遍。本文记录对拍怎么跑、比什么、规整规则、差异类别和一次实跑的结果，供下次升级 capstone 时复跑。

## 怎么跑

对拍套件 `OtoolAgreementTests`（`Tests/CapstoneTests/OtoolAgreement/`）按需运行：只有环境变量 `CAPSTONE_OTOOL_AGREEMENT=1`、并且 `xcrun` 找得到 `otool` 和 `nm` 时才跑，平常的 `swift test` 里它显示为 skipped、不会失败。

```bash
CAPSTONE_OTOOL_AGREEMENT=1 swift test --filter OtoolAgreementTests
```

再设 `CAPSTONE_OTOOL_AGREEMENT_REPORT_DIRECTORY=<目录>`，每个样本的完整报告会写成 `<目录>/<文件名>-<架构>.txt`。不设也有：报告写到标准错误，并作为 Swift Testing 的 attachment 挂在 `decodesEverySampleLikeOtool` 上。M3 Ultra（28 核）上八个样本并行，一次约 65–90 秒。

成败只认 `swift test` 的退出码。

样本是跑测试那台 Mac 上的系统与 Xcode 二进制，不是 fixture。某个样本这台 Mac 上没有——Xcode 不在 `/Applications/Xcode.app`、系统还没有 `arm64e.x1` 切片——时，那个样本的两个测试用例都跳过（`Test.cancel`），原因写到标准错误（`skipped, <样本> is not on this Mac: …`），不算失败；有没有按文件是否存在、`xcrun lipo -archs` 列不列出那个架构判断（`OtoolAgreementSample.missingReason`，由不按需运行的 `OtoolAgreementSampleTests` 守住）。

## 比什么

两个测试，参数都是下面的样本，每个样本只跑一次 otool 和一次解码，两个测试共用结果（`OtoolAgreementCache`）。

- **`decodesEverySampleLikeOtool`**：`__TEXT,__text` 的每个字，Capstone 的助记符和操作数与 otool 的比较。引擎与 MachOKitExtensions 的 `MachODisassembly` 用的一样：`Disassembler<AArch64>(mode: .appleProprietary, skipData: SkipData())`，解不出的字当数据跳过（`isData`），记进下面的「解不出」类别后接着解。两边先各自过一遍规整规则；规整后仍不同的，要么落进一个具名的差异类别，要么让测试失败。另外两项也让测试失败：
  - `capstoneCouldNotDecode`（报告类别）：otool 认得而 Capstone 解不出的字。
  - 「otool 解得出、Capstone 标为 illegal」（报告里的 `decoded by otool, marked illegal by capstone`）：Capstone 解出了指令、却标 `isIllegal`（架构不允许的写法，比如回写到自己传输寄存器的载入）。这类字照常参与文本比较，Capstone 印出的文本也可能与 otool 一致，但 `MachODisassembly` 把 `isIllegal` 的字印成 `.long`，注解汇编里就丢了一条 otool 认得的指令。
- **`addressOperandsAgreeEverywhere`**：三类地址操作数逐条数值相等——分支与调用的目标（`b`、`bl`、`b.<cond>`、`bc.<cond>`、`cbz` / `cbnz`、`tbz` / `tbnz`）、`adrp` 算出的页和 `adr` 算出的地址、字面量 `ldr` / `ldrsw` / `prfm` 的地址。比的是 Capstone 的 operand detail，不是它印出来的文本，因为下游读的是 detail。otool 印成读不出地址的形式的（分支目标印成 `nm --defined-only` 查不到的名字、`adrp` 的操作数不是页数等）不参与比较，报告的 `address operands not comparable` 一行给出总数，下面按原因分列；结果表也记这个数，免得比较悄悄缩水。

Capstone 的 detail 里地址放在哪，下游要知道：

- 分支、`adrp`、`adr` 的地址是最后一个 `imm` 操作数，已经是绝对地址（`adrp` 是页地址）。
- **字面量 load 的地址不是 `imm`**，而是一个 `mem` 操作数：`base` 为 `.invalid`、没有 `index`，`displacement` 就是绝对地址（`ldr q1, 0x2bc0` 的 displacement 是 `0x2bc0`）。

## 原始字与参考文本从哪来

- 一次 `xcrun otool -arch <架构> -tVj <文件>`：`-j` 在每行印出指令的 32 位字，所以原始字和参考反汇编出自同一次运行，不会错位；不需要 Mach-O 解析，swift-capstone 也就没有为此新增依赖。otool 解不出的字印成 `.long 0x…`。
- 这个 otool（Xcode 27.2，cctools-1040、LLVM 21）的 `-tv` 和 `-tV` 输出逐字节相同：两者都会把有符号的分支目标印成符号名（`bl _objc_msgSend$copy`、`b "_foo:"`）。所以符号名不靠换选项去掉，而是用 `xcrun nm -arch <架构> --defined-only` 查回地址（规则 `symbolicTargetResolved`）。
- 逐行解析在 `OtoolListing`；`nm` 的读取和跑工具的代码在 `OtoolTools.swift`。

## 样本

| 样本 | 切片 | 为什么选它 |
|------|------|-----------|
| `/System/Library/CoreServices/Finder.app/Contents/MacOS/Finder` | `arm64e`、`arm64e.x1` | 最大的样本（约 210 万条），ObjC 与 Swift 混写 |
| `/System/Library/CoreServices/ControlCenter.app/Contents/MacOS/ControlCenter` | `arm64e`、`arm64e.x1` | 约 170 万条，`__text` 里夹着跳转表数据 |
| `/System/Applications/Calculator.app/Contents/MacOS/Calculator` | `arm64e`、`arm64e.x1` | 剥了符号、otool 不划函数的小样本 |
| Xcode 的 `DVTFoundation.framework` | `arm64` | 保留本地符号，otool 大量把分支目标印成符号名；dylib，`__TEXT` 在 0 |
| `/usr/lib/dyld` | `arm64e` | 唯一含字面量 load 的样本（其余七个一条都没有），还有大量 `mrs` / `msr` 和 `__text` 里的数据 |

`arm64e.x1` 切片用了 FEAT_PAuth_LR（`pacibsppc`、`autibsppc`、`retabsppc`）和 FEAT_CPA（`addpt`），otool 能直接用 `-arch arm64e.x1` 读。dyld 是在提案样本之外补的，原因见上表。

## 规整规则

规则集中在 `OtoolListing.Rule`，每条有名字，报告里按名字计数它改了多少条指令。

| 规则 | 作用在 | 去掉的差异 |
|------|--------|-----------|
| `commentRemoved` | otool | ` ; …` 注释（symbol stub、literal pool、adrp 的页） |
| `symbolicTargetResolved` | otool | 印成符号名的分支目标换回地址；同名符号有几个地址时（不同文件的本地符号），Capstone 的目标是其中之一就算一致 |
| `adrpPageCountToAddress` | otool | otool 把 `adrp` 印成页数（`adrp x0, 328`），换成页地址 |
| `adrOffsetToAddress` | otool | otool 把 `adr` 印成相对本指令的偏移（`adr x10, #16`），换成地址 |
| `zeroAddress` | Capstone | Capstone 把地址 0 印成 `0`，其余地址都是十六进制（dylib 里 `adrp x0, 0`） |
| `appleVectorSyntax` | Capstone | otool 用 Apple 的向量写法，arrangement 写在助记符上（`mov.16b v0, v1`、`mov.s v0[1], w8`）；Capstone 用 LLVM 的通用写法，写在每个寄存器上。Capstone 的文本改写成 Apple 写法：第一个 arrangement 挪到助记符上，寄存器上的全部去掉。两个例外：otool 自己就印通用写法的（`fcvtn v1.2s, v0.2d`）不改；把元素复制进标量寄存器的 `mov` / `dup`（`mov d9, v0[1]`）助记符不加后缀 |
| `immediateRadix` | 两边 | otool 的 `#` 立即数除 bitfield 的位置和宽度外都是十六进制，Capstone 不超过 9 的印十进制、其余十六进制；两边的整数立即数都改写成十进制，浮点立即数不动 |
| `systemRegisterCase` | 两边 | otool 把没有名字的系统寄存器印成大写（`S3_6_C15_C1_5`），Capstone 小写；`mrs` / `msr` 的操作数按小写比较 |

**已知的局限**：`appleVectorSyntax` 只保留第一个 arrangement，源操作数的 arrangement（`ushll.2d v0, v1, #0` 里 `v1` 的 `.2s`）在 otool 的写法里本来就不出现，所以这部分对拍不到。

## 差异类别

规整后仍不同的，归进 `OtoolListing.DifferenceCategory`：

| 类别 | 含义 | 让测试失败吗 |
|------|------|-------------|
| `otoolCouldNotDecode` | otool 印 `.long`，Capstone 解出了指令 | 否 |
| `capstoneCouldNotDecode` | otool 解出了，Capstone 解不出 | **是** |
| `bothCouldNotDecode` | 两边都解不出：`__text` 里的数据，比如跳转表 | 否 |
| `pointerAuthenticationLabelDropped` | Capstone 的错误，见下一节 | 否（已登记，不在本步修） |
| `systemRegisterNamedOnlyByOtool` | otool 认得这个系统寄存器的名字，Capstone 只印编码（`mrs x9, TINDEX_EL0` 对 `mrs x9, s3_3_c4_c0_3`）。Capstone 的通用名直接从指令字读出，指的是同一个寄存器 | 否 |

落不进任何类别的差异按「助记符不同 / 操作数不同」分开计数，并让 `decodesEverySampleLikeOtool` 失败。

## FEAT_PAuth_LR 的 label 被丢掉

`autiasppc`、`autibsppc`、`retaasppc`、`retabsppc` 带一个 label 操作数：配对的 `pac…sppc` 指令的位置，编码成 16 位、单位 4 字节的**负**偏移（imm16 在第 5–20 位）。otool 印 `autibsppc #-0x54`，Capstone 一律印 `autibsppc #0`，detail 里的 `imm` 也是 0。例：`0xf3a002bf` 的 imm16 是 21，label 是 −84 = −0x54。

根因在 capstone 的 `arch/AArch64/AArch64Disassembler.c` 的 `DecodePCRelLabel16`：移植时把 LLVM 里 `tryAddingSymbolicOperand` 那一段注释掉了，却把它失败时的退路（`ImmVal = -ImmVal` 之后 `addOperand(createImm(ImmVal))`）也一起删了，操作数从没加进 `MCInst`。修法是补回取负和 `MCOperand_CreateImm0(Inst, ImmVal)`；补回后，因为打印走 `printAlignedLabel`，Capstone 会把它印成绝对地址（与 otool 的 `#-0x54` 又成了拼写差异）。

它不属于 `addressOperandsAgreeEverywhere` 比较的三类地址，所以本步只登记、不修。x1 切片上很常见：Finder x1 35,177 条、ControlCenter x1 24,450 条、Calculator x1 2,932 条。

## 一次实跑的结果

2026-12-07，macOS 27.2.1（26B131）、Xcode 27.2（27B52）的 otool（cctools-1040、LLVM 21），capstone 6.0.101（远端发布版），引擎开 `skipData`。八个样本共比较 9,304,376 个字、2,481,810 个地址操作数；**地址操作数差异 0**，不可比较而没比的地址操作数 0，规整后无法归类的差异 0，Capstone 解不出而 otool 解得出的字 0，otool 解得出、Capstone 标为 illegal 的字 0。除这两项新计数外，各数与 2026-12-06 不开 `skipData` 的那次逐个相同。

| 样本 | 比较的字 | 规整后一致 | 地址操作数（其中字面量 load） | 不可比较的地址操作数 | otool 解得出、Capstone 标 illegal | 归类的差异 |
|------|---------:|-----------:|-----------------:|---:|---:|-----------|
| Finder arm64e | 2,126,866 | 2,126,866 | 620,880 | 0 | 0 | — |
| Finder arm64e.x1 | 2,085,810 | 2,050,633 | 608,272 | 0 | 0 | `pointerAuthenticationLabelDropped` 35,177 |
| ControlCenter arm64e | 1,745,555 | 1,745,555 | 418,768 | 0 | 0 | `bothCouldNotDecode` 8 |
| ControlCenter arm64e.x1 | 1,690,599 | 1,666,149 | 405,383 | 0 | 0 | `pointerAuthenticationLabelDropped` 24,450；`bothCouldNotDecode` 8 |
| Calculator arm64e | 258,707 | 258,707 | 59,027 | 0 | 0 | — |
| Calculator arm64e.x1 | 252,213 | 249,281 | 57,566 | 0 | 0 | `pointerAuthenticationLabelDropped` 2,932 |
| DVTFoundation arm64 | 974,972 | 974,972 | 276,417 | 0 | 0 | — |
| dyld arm64e | 169,654 | 169,370 | 35,497（7） | 0 | 0 | `systemRegisterNamedOnlyByOtool` 284；`otoolCouldNotDecode` 4；`bothCouldNotDecode` 273 |

「比较的字」不含两边或 otool 解不出的字，所以与 `bothCouldNotDecode`、`otoolCouldNotDecode` 不重叠。dyld 的 4 个 `otoolCouldNotDecode` 都在它放进 `__text` 的 SHA-256 常量表 `K256`（`0x820d0` 起）里，是数据，不是代码；例如 `0x9bdc06a7`，Capstone 解成 `umulh`，但它的 Ra 字段（第 10–14 位）是 1，不是编码要求的 `11111`，LLVM 因此拒绝。Capstone 对这类「应为 1」的位更宽松，落在数据上无害。dyld 的 7 条字面量 load 里，4 条 `ldr q…`（`0x2cb4` 等）是真正的代码，另外 3 条（`prfm`、`ldr d28`、`ldrsw`）也在 `K256` 里，是数据被当成指令解出来的，但地址照样一致。

规则的命中数（八个样本合计）里，`immediateRadix` 和 `commentRemoved` 最多；`symbolicTargetResolved` 只在保留符号的 DVTFoundation（55,273）和 dyld（11,056）上出现；`zeroAddress` 只在 `__TEXT` 位于 0 的 DVTFoundation（51）和 dyld（32）上出现。

## 升级 capstone 之后

复跑上面的命令。退出码非 0 时看报告的「Unexplained」和「Address differences」两节：新出现的拼写差异加一条规则或类别，写明理由；地址操作数的差异先对照 ARM 架构手册的编码确认是谁错，Capstone 错了就修 capstone fork 并带上游风格的 MC 测试。修好 `DecodePCRelLabel16` 后，`pointerAuthenticationLabelDropped` 会变成 0，`autibsppc` 一类的差异会以「Capstone 印绝对地址、otool 印偏移」的形式重新出现在「Unexplained」里，届时给它加一条规则。
