# 代码库体检 2026-12-26

- **分支与提交**: `next` @ `d0a7c9a`，与 `main`、`origin/next` 相同（工作树只有一个未跟踪的符号链接 `CLAUDE.md` → `AGENTS.md`）
- **范围**: 首次体检。改动集为近 30 天（自 `11fe5ae` 起 22 个提交、44 个文件）；手写代码共约 5.8k 行，全部模块都深审；全仓机械扫描
- **降级**: 全程只读代码，没有构建、没有跑测试，下面的「判定」都是对着源码走查得出的。未装 `pmd`、`periphery`，死代码靠 `rg` 搜索判断。补漏由主线程做，补到的两条另经独立复核
- **对照已裁决清单**: 跳过 4 条（`mode` / `syntax` 只能叠加、`cas` 的基址寄存器、bpf.h 的小节标题、空输入的残留错误）
- **capstone 源码**: 核对用的是 fork 6.0.102

下文「生成器」指 `Sources/CapstoneEnumsGenerator/CapstoneEnumsGenerator.swift`，`Mapping` 指 capstone 的 `arch/AArch64/AArch64Mapping.c`。

## 总评

引擎本身很稳：缓冲复用、嵌套解码、skipdata 回调、助记符指针的所有权、初始化失败时的释放都对着 capstone 源码核过，没有内存安全或生命周期问题。机械规则几乎没有违反，重复代码只占 0.64%。

问题集中在两处。一是**照搬 capstone 详情里不可靠的字段**：后变址的标志、`rprfm` 的提示值在上游就是错的，封装层没有兜住，文档却写着「已经给出正确结果」。二是**依赖范围与生成的枚举脱节**：枚举编号只对应某一个 capstone 补丁版本，清单却放行以后所有 6.x，6.x 用户现在就会遇到指令认错。

最该先处理的是第 1、2 条。第 1 条三个下游都在用，第 2 条已经影响发布出去的版本。

## 严重 bug

### 1. 带寄存器步长的后变址访存被判成「不写回基址」

- **位置**: `Sources/Capstone/AArch64+InstructionView.swift:104-108`（`writesBackBaseRegister`）与同文件的 `isPostIndex`；根源在 `Mapping:2112-2119`
- **判定**: CONFIRMED
- **失败场景**: 字节 `00 70 c1 4c`，即 `ld1 {v0.16b}, [x0], x1` → 两个属性都是 `false`，而 x0 被更新了；同一条指令的 `registersAccessed().written` 又含 x0，自相矛盾
- **机制**: capstone 只在步长寄存器是 XZR（立即数形式）时置 `post_index`；它的文本回退找的是 `x0], #<位移>`，寄存器步长匹配不到；封装层再看文本里的 `]!`，后变址没有它
- **能复现吗**: 能，一条指令即可。现有测试 `InstructionInformationTests` 只覆盖立即数形式
- **新的还是旧的**: 早已存在，默认分支上有。封装层的判断引入于 `f8d259f`（2026-10-17，expose v6's alias, illegal and real-detail information），C 端是上游 `ef89b18a`（2023-11-15，AArch64 auto-sync）
- **值不值得修**: **建议修，优先级最高**。swift-disassembler 的取值与地址跟踪、MachOSwiftSection 的 thunk 解码、swift-decompiler 的提升器都用这两个属性判断基址是否变化；带步长的 NEON 访存是图像、编解码循环里的普通代码
- **以前修过吗**: 没有。提案 0002 只实测了立即数形式；[已裁决清单](../../Internal/ReviewVerdicts.md)里 `cas` 那条说该属性「已经给出正确结果」，对这类指令不成立，修好前那句话要改。上游的 #1944 标题相近，改的是 Python 绑定，与此无关
- **同类实例**: `ld1`–`ld4`、`st1`–`st4`、`ld1r` 等所有 `[Xn], Xm` 形式；`ldapr x0, [x1], #8`、`ldapr w0, [x1], #4`、`ldiapp …, [x2], #16`（步长是写死的文本，`mem.disp` 为 0，同样匹配失败）；下面的第 3 条
- **修法落点**: 封装层在 `writeback` 为真、且文本含 `], ` 时判为后变址，可以把第 1、3 条和上面的同类一次解决；或在 fork 里修 `PostIncOperand` 与三个写死文本的形式

### 2. 依赖范围放行编号不同的 capstone，指令会被静默认错

- **位置**: `Package.swift:137`，`from: "6.0.102"`
- **判定**: CONFIRMED
- **失败场景**: 6.0.102 在指令枚举中间插入了 `tchangeb` 等，`tcommit` 从 1252 变成 1254，`udf` 从 1284 变成 1288。已发布的 6.0.0、6.0.1（`from: "6.0.100"`）、6.1.0 与 7.0.0（`from: "6.0.101"`）都会解析到 6.0.102，`tcancel` 之后的指令 `identifier` 全部错位，编译和运行都不报错
- **能复现吗**: 能，写法 `from: "6.1.0"` 的项目更新依赖即可。用 `from: "7.0.0"` 的会一起升到 7.1.0，没事；锁在 7.0.0 又单独更新 capstone 的会中招
- **新的还是旧的**: 6.x 与 7.0.0 的故障从 6.0.102 发布（2026-12-22）起存在；7.1.0 要等 fork 下一次重新编号才触发。默认分支上有
- **值不值得修**: **建议修**。后果是静默认错指令。防线都不管用：`EngineVersion` 只有主次版本号，6.0.101 与 6.0.102 都是 `6.0`；CI 的 `--check` 只提醒维护者，保护不了已发布的版本
- **以前修过吗**: 知道编号会顺移，但只处理了一半。提案 0005 的决策日志写明 7.0.0 不能配 6.0.102，对策是两个版本紧挨着发，并在 README 的对应表里说明；清单里没有加上限，也没有讨论过上限
- **同类实例**: README 第 29 行「6.0.102 or later」对以后会重新编号的版本不成立
- **修法落点**: 改成 `exact:` 或 `"6.0.102" ..< "6.0.103"`；要不要给 6.x 补发一个收窄范围的版本，由用户决定。代价是 capstone 每发一个补丁版本，本包都要跟着发

### 3. 打开 `unsignedImmediates` 后，负步长的后变址丢失写回标志

- **位置**: `Sources/Capstone/AArch64+InstructionView.swift:92-108`；根源在 `Mapping:333-338`
- **判定**: CONFIRMED
- **失败场景**: `Disassembler<AArch64>(unsignedImmediates: true)` 解码 `ldr x0, [x1], #-0x10` → `isPostIndex` 与 `writesBackBaseRegister` 都是 `false`，不开该选项时都是 `true`。文本印成 `#0xfffffffffffffff0`，capstone 却拿 `x1], #-0x10` 去匹配
- **能复现吗**: 能，`ldp` / `stp` 同理。正步长与前变址不受影响
- **新的还是旧的**: 早已存在，默认分支上有。C 端是上游 `ef89b18a`；封装层文档那句「Only the printed text changes, not the operands」来自 `2abf273`（2026-10-17）
- **值不值得修**: **建议与第 1 条一起修**，单看只影响打开该选项的人（目前三个下游都没开）
- **以前修过吗**: 没有，也没有有意为之的说明

### 4. `rprfm` 的提示值错成普通 `prfm` 的，枚举的结尾标记会冒充真实取值

- **位置**: `Sources/Capstone/AArch64Operand.swift:219-235` 与同文件的 `decode`；根源在 `Mapping:1794-1807`
- **判定**: CONFIRMED
- **失败场景**:
  - `1c 48 a0 f8` 印成 `rprfm pldstrm, x0, [x0]`，`systemOperand.value` 却是 `.prefetch(.pldl3keep)`，应为 `.rangePrefetch(.pldstrm)`。C 端查错了表，`sub_type` 也写成 `PRFM`，所以封装层的 `.rprfm` 分支从来走不到
  - `18 78 a0 f8`（`rprfm #24`）得到 `.prefetch(.ending)`，`e0 ff 3f d5`（`mrs x0, S3_7_C15_C15_7`）得到 `.systemRegister(.ending)`，都应该是 `.raw`。生成的枚举带着头文件的结尾标记 `ending`，取值恰好等于没有名字的编码
- **能复现吗**: 能，前两组字节就在 capstone 的 `tests/MC/AArch64/rprfm.s.yaml` 里
- **新的还是旧的**: 早已存在，默认分支上有。C 端是上游 `ef89b18a`，上游 `next` 仍是错的；封装层的分支来自 `9db27e3`（2026-09-21），`ending` 来自 `10fd95d`（2026-09-21）
- **值不值得修**: **建议修，不急**。指令少见，`identifier` 与文本都对，错的是提示值。两半要一起修：只修 C 端，`rprfm #6` 会撞上 `AArch64Rprfm.ending`
- **以前修过吗**: 没有。提案 0005 已把「删掉枚举里的 `ending`」列进 8.0，理由是它不是真实取值，但没提它会从 `value` 里冒出来
- **修法落点**: fork 改查 RPRFM 表并写 `AARCH64_OP_RPRFM`；封装层的 `decode` 把 `Sysreg`、`Prfm`、`Rprfm` 的 `ending` 当成查不到。不能对所有枚举一刀切：`Svcr`、`Svepredpat`、`Pstateimm015` 的 `ending` 是真实取值的别名

### 5. 头文件解析出错时，生成器照样写出错误的枚举值并以 0 退出

- **位置**: 生成器 449（枚举）与 957（架构表）
- **判定**: CONFIRMED
- **失败场景**: `--include` 指向缺 `cs_operand.h` 的目录 → `AARCH64_OP_MEM` 等的初始化式丢失，取值变成「前一个加 1」，生成器写出错误的 `*Enums.swift` 并报告成功
- **能复现吗**: 能。取值规则用系统 `clang` 验证过，生成器端到端没跑。直接运行时错误会印到 stderr；经插件运行时连这个也看不到，插件只在非零退出时显示 stderr
- **新的还是旧的**: 早已存在，默认分支上有。引入于 `241da57`（2025-12-19，Add enum generator plugin），`10fd95d`（2026-09-21）照抄了一处
- **值不值得修**: **建议修，成本低**。只有维护者会踩到，git diff 会很显眼，但它违反 `CodeGeneration.md` 贯穿始终的原则「看不懂的输入就报错中止」
- **以前修过吗**: 没有，「已知降级」里也没列
- **修法落点**: 两处解析之后，诊断里有 error 或 fatal 就抛 `GenerationError`；动手前先确认现在的正常运行没有既存错误

## 较轻的正确性问题

没到「严重」门槛，目前没有实际损害，或只影响还没适配的架构。

| 位置 | 问题 | 来历 | 建议 |
|------|------|------|------|
| 生成器 600-609 | 枚举里个别常量前缀不合规时静默跳过。wasm.h 的两处上游笔误 `WASN_INS_I64_GT_S`、`WASP_INS_I32_TRUNC_S_F32` 让 `WasmIns` 缺 85 与 168。同类：宏的数值看不懂时也静默跳过（生成器 498、546），移位表达式的底数看不懂时当成 1（生成器 836） | `733e96e`（2025-12-22） | 修：改成报错，两处笔误显式登记 |
| 生成器 819-825（`isBitmaskEnum`） | 11 个架构的操作数类型被误判成按位标志，生成为 `OptionSet`（`X86Op`、`MipsOp`、`PpcOp` 等），能写出 `[.reg, .imm]` 这种没有意义的值 | 规则来自 `241da57`；误伤由 `10fd95d` 带进来，v5 时还是枚举 | 修：趁这些架构还没适配，越晚改破坏越大 |
| `AArch64+InstructionView.swift:66-72` 与生成器 600-609 | `groups` 静默丢掉 capstone 放在同一数组里的架构特性，例如 `retaa` 需要的 `HASPAUTH`，也没有别的 API 能读到。128 个特性常量又被按最后一个下划线拆进 11 个枚举，出现 `AArch64FeatureHaspan.rwv` 这种名字；Mips、Ppc、Arm 也有同样的拆分 | 读取端 `c7facec`（2026-10-17），拆分 `10fd95d` | 修：先把特性合成一个枚举，再加一个「所需特性」属性；至少先在 `groups` 的文档里写明 |
| `Plugin.swift:51-52` | 先把 stdout 读完才读 stderr，stderr 超过约 64 KB 时互相等死。**待确认**：正常运行的 stderr 几乎为空，要大量头文件报错才可能到量。同类：生成器 863 给 `xcrun` 的 stderr 管道从不读取 | `da3e100`（2026-10-21）为避免管道写满改过一次，只解决了一半 | 顺手修 |
| `Mapping:1197-1199` | `details: .realInstruction` 下，`ret` 的读寄存器列表里 `lr` 出现两次 | 上游 `c34034c8`（2025-06-17） | 不修，见文末 |

## 规则

### 新增违规（近 30 天）

| 规则 | 位置 | 说明 |
|------|------|------|
| 标识符不缩写、不截断（全局指令「编码风格」） | `Tests/CapstoneEnumsGeneratorTests/CapstoneEnumsGeneratorTests.swift` | 新增的一条用例又写了 `tempDir`、`includeDir`、`outputDir`；同一时期加的辅助函数用的是 `temporaryDirectory` |

### 存量计数

| 规则 | 模块 | 本轮 | 上轮 | 变化 |
|------|------|------|------|------|
| 标识符不缩写、不截断 | 生成器与命令行 | 14 | — | — |
| 同上 | 测试 | 22 | — | — |
| 同上 | 插件 | 1 | — | — |
| 同上 | Capstone、cstool | 0 | — | — |
| SwiftLint（只算本仓库文件） | 全仓 | 56，其中 43 条是尾逗号误报 | — | — |

生成器里的存量：`args`、`env`、`enumDecl`、`lhsString`、`rhsString`、`altPrefix`、`prefixWithoutArch`，以及 `ArchitectureConfig` 等四处 `Config`（同文件另有完整拼写的 `OperandConfiguration`）。其余机械检查（中文注释、`internal import`、单字母泛型、XCTest、生成文件头）都是 0。

### 文档与代码不符

规则是「文档与代码同批次落地」。六条都已核实：

1. **README 写支持 Swift 6.2**（第 29–31 行），`Disassembler.md` 写最低 6.3，CI 与 `AGENTS.md` 也只保证 6.3。6.2 从没实测过。引入于 `d7961cb`（2026-09-21），0004 把下限定为 6.3 时漏改。
2. **`--check` 并非「writing nothing」**：生成器 100-101 仍会创建输出目录和 `.clang-module-cache`；`--output` 打错时会凭空建出目录。`d7961cb`。
3. **生成器 938-939 的注释写「v6 reorders nothing today」**，与 `Architecture.swift` 开头、`CodeGeneration.md` 矛盾，会误导人改回手写架构表。`10fd95d`。
4. **生成器 230-231 的注释说没配置的架构仍用手写封装**，手写封装已随 7.0.0 删除。`9db27e3`，`477d82d` 删封装时漏改。
5. **插件的说明是错的**：`Package.swift:172` 命令说明为空，174 的写权限理由写「creates a enum file at the root of the package」，实际改写 `Sources/Capstone` 下二十多个文件；这句话是用户授权时看到的。`a40a55d`、`d910111`。`AGENTS.md:50` 也写成「package root」。
6. **`ReviewVerdicts.md` 说 `writesBackBaseRegister` 已经给出正确结果**，被第 1 条推翻。

## 代码异味与层次

1. **`TMS320C64xEnums.swift` 的文件名与生成器推出的 `Tms320c64xEnums.swift` 大小写不同**（生成器 363）。只因本机的卷不区分大小写才对得上；在区分大小写的卷上，`--check` 报过时，重新生成会多出一份重复定义。旧文件名 2020 年就有。建议修：给该文件改名。
2. **`.swiftlint.yml` 没有排除 `.build/` 与 `.worktrees/`**：`swiftlint lint` 报 629 条，只有 56 条属于本仓库，等于没法用；又没关 `trailing_comma`，与 `AGENTS.md`「prefer … trailing commas」相反。配置写于 2020 年。建议修，两行配置。
3. **`AArch64.Operand.value` 手写了一份「类型 → 访问器」的对应**（`AArch64Operand.swift:68-83`），与生成器配置重复。新操作数类型加了访问器却漏改这里时，会静默返回 `nil`，编译和双向检查都不报。更简单的形状：由生成器一并生成 `value`。`c7facec`。
4. **`unconfiguredArchitectures` 是错误枚举的一员，却从不抛出**（生成器 15、111），只借它的描述拼一句警告。更简单的形状：删掉这个 case，直接写警告文字。`10fd95d`。
5. **每个架构都要重复写 `macroOptionSets: [], macroEnums: []`**（生成器 268-398），因为初始化器没给默认值，后两个参数却有。补 `= []` 即可。`9db27e3`。
6. **生成器用正则加数花括号解析 C 结构体**（882-925），同文件已用 libclang 解析同一个头文件。见「建议不修」。
7. **生成器一个文件 1201 行，解析、命名、渲染都在一个 `private extension` 里**，测试只能经 `generate()` 整体进行。见「建议不修」。

## 重复代码

1. **两个宏解析函数近乎逐行相同**（生成器 475-526 与 528-574，约 50 行），只差一个名单过滤和一个布尔值。已经造成过代价：`3d0f8d0`（2026-10-17）修撞名时两处都得改。合并成一个带可选名单与 `isOptionSet` 参数的函数，行为不变。`733e96e`。
2. **测试里 7 处手抄临时目录搭建，且没有一处清理**，每跑一次测试留下一批目录。4 处可以直接改用已有的 `generatedArmEnums(from:)`，其余 3 处共用一个负责清理的辅助函数。`733e96e` 起逐步累积，辅助函数 `7592827`（2026-12-22）才加。
3. **`.structure` 与 `.handWritten` 两种配置生成的代码逐字相同**（生成器 1085-1098），注释却说后者的访问器是手写的。合并成一种，把说明放进配置注释。`9db27e3`。

## 死代码

认定前都在全仓（含隐藏文件、CI、文档、测试、示例，排除 `.build` 与 `.worktrees`）搜过符号名。

1. **`.package.env`**：读它的代码在 `bec414c`（2026-09-11）就删了，提交说明写明要去掉它，文件漏删。内容是 `USING_LOCAL_DEPENDENCIES=1`，会让人以为默认走本地依赖。
2. **`moduleCache` 参数链与 `.clang-module-cache` 目录**（生成器 97、101 等 8 处）：只传了 `-fmodules-cache-path`，从没传 `-fmodules`，目录建于一年前，至今是空的。`241da57`。
3. **`Capstone` target 的 `cSettings`**（`Package.swift:155-157`）：该 target 没有 C 源码，capstone 的公开头文件也不看这些宏。旁边 `swiftSettings` 里的同名定义有用，不能一起删。`c3059d9`（2026-03-21）。
4. **`LocalSearchPath` 的 `isRelative`、`isEnabled` 与可变参数**（`Package.swift:24-55`）：只剩一处调用，永远传同样的值，`else` 分支走不到。`bec414c` 之后失去唯一的另一种用法。
5. **`optionalEnumCast` 的可变参数整数版**（`Utils.swift:34-39`）：逐个调用点按重载规则推过，没有一处选中它。删后要编译确认。`477d82d` 清理没人用的重载时漏掉。
6. **`--input` 别名**（命令行入口第 14 行、插件第 15 行）：没有任何文档或调用方提到。见「建议不修」。

## 建议不修（用户已确认，登记进已裁决清单）

| 发现 | 理由 | 重新判断的条件 |
|------|------|---------------|
| `ret` 在 `.realInstruction` 下 `lr` 重复出现 | 上游行为；不漏报、不多报寄存器，只是重复，按集合用没有影响 | 有调用方按次数统计寄存器读取 |
| 生成器用正则解析 C 结构体 | 对现有头文件没有解析错误，双向检查会拦住漏掉的成员；换成 libclang 还要自己展开匿名 union | 适配下一个架构时它解析不了那个结构体 |
| 生成器单文件过长 | 纯结构问题，没有造成错误；拆分的收益要到继续适配架构时才体现 | 开始适配第二个架构 |
| `--input` 别名 | 只占两行，删掉可能弄坏仓库外的手敲命令 | 下一次改命令行参数时 |

## 处理结果（2026-12-26）

- **第 1、3 条已修**：`isPostIndex` 与 `writesBackBaseRegister` 改为同时看打印形式，做法见
  [实现说明](../../Internal/Disassembler.md#后变址访存靠打印形式兜底)。`InstructionInformationTests` 新增的 10 组输入修复前全部失败，
  修复后通过。没有补的是步长本身：寄存器步长以及 `ldapr`、`ldiapp` 的 `displacement` 仍是 0，下游推进基址时要自己判断。
- **第 2 条已修**：清单改用 `exact:`，升级步骤见[代码生成](../../Internal/CodeGeneration.md#capstone-的版本用-exact-钉死)。守编号的
  测试放到 7.0.0 上、配 capstone 6.0.102 时失败，证实已发布的版本确实会认错指令。6.x 不补发，README 写明要自己钉住
  capstone 的版本。
- **第 4、5 条未修**，较轻的问题与结构类发现也都未动。
- 「文档与代码不符」的第 6 条随第 1 条一起改正。

## 下一轮

- 全部模块本轮都已深审，下一轮先审新改动，再从 `Capstone` 开始轮转。
- 本轮没覆盖：生成的枚举内容只核对了常量数量与抽样取值；没有实跑任何复现。
- 存疑、没算作发现：`OtoolAgreement.md` 的实跑结果停在 2026-12-07 与 capstone 6.0.101，之后重跑过但没更新。它写明了日期，不算错；要不要跟着最新一次更新，由维护者定。
