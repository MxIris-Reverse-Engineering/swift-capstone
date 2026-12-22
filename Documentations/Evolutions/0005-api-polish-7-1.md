# 0005 - 7.1：寄存器属性、少拷贝的操作数读取与自动检查

- **状态**: Implemented
- **作者**: JH
- **创建日期**: 2026-12-22
- **最后更新**: 2026-12-22
- **所属愿景**: 无
- **关联提案**: [0003 - 用新 Swift 特性重写封装层](0003-rewrite-with-modern-swift.md)、[0004 - 重写之后的现代化收尾](0004-modernization-follow-up.md)
- **实现分支 / PR**: `feature/api-polish-7-1`
- **配套文档**: [实现说明：解码引擎](../Internal/Disassembler.md)、[实现说明：代码生成](../Internal/CodeGeneration.md)（均为更新）
- **网页版**: 同目录同名的 `.html`

## 摘要

不破坏现有代码的一批改进，发 7.1.0。调用方能直接问一个寄存器的编号、位宽和它所属的完整寄存器，不用再自己
换算；逐个读操作数时不再每次拷贝整个操作数数组；生成的枚举去掉约两万行无用注释，代码补全和文档里只剩有意义的
说明；仓库第一次有自动检查，生成文件过期或某个架构编不过时会直接报红。7.0.0 之后已修好、还没发版的问题随这一版
一起发出。

## 动机

**三个下游各自手写了同一套寄存器换算。** 都是从 `AArch64Reg` 求「几号寄存器、多宽、`w5` 属于哪个寄存器」：

- MachOSwiftSection：`CapstoneThunkDecoder.thunkRegister(from:)` 对 `rawValue` 做区间减法，另有
  `isDoubleWordRegister(_:)`。
- swift-disassembler：`ValueSourceTracking.swift` 的 `generalRegisterNumber(_:)`，同样的区间减法再写一遍。
- swift-decompiler：`ARM64Register.canonicalName(of:)` 与 `defaultBitWidth(of:)` 把枚举 case 的名字转成字符串，按
  首字母和数字判断，每创建一个寄存器值就做两次反射加字符串处理。

这些写法依赖原始值连续、case 名字的拼法这类本包没有承诺的细节，capstone 升级一变，三处会各自悄悄出错。

**读一个操作数会拷贝全部 16 个的空间。** `operand(at:)` 是给「只读一两个操作数」准备的入口，DocC 文章也说流式读取
「不拷贝你没要的东西」。实际上它每次先把整个 C 数组（16 × 72 = 1152 字节）拷到栈上，再取其中 72 字节；
`operands` 同样先整块拷贝。

**生成的枚举里大部分注释是噪音。** 23 个枚举文件共 23,199 行文档注释，其中 20,141 行（87%）是
`generated content <…> begin clang-format off` 这类标记；`Different system operands.` 这样的小节标题也重复挂在 25 个
常量上。它们会出现在 Xcode 的快速帮助和 DocC 页面里。

**没有任何自动检查。** 仓库没有 CI。README 写着 `--check`「应该由 CI 运行」，实际全靠手动；所有架构能否编过、
`AARCH64,SH` 组合的测试同样如此。

**一处死文件。** `Sources/Ccapstone/` 的两个文件是用系统库时代留下的，`Package.swift` 里没有对应的 target，
`Ccapstone` 模块现在来自 capstone 包。

## 前期调研

- **寄存器枚举的构成**（`Sources/Capstone/AArch64Enums.swift`，`AArch64Reg`，704 个 case，含 `invalid` 与 `ending`）：
  `x0`–`x28`、`w0`–`w30`、`b` / `h` / `s` / `d` / `q` / `z` 的 0–31 各自是一段连续的原始值。`x29`、`x30` 是 `fp`、`lr`
  的别名，`ip0`、`ip1` 是 `x16`、`x17` 的别名。capstone 没有单独的 `v` 寄存器，用 `q` 加操作数的
  `isVectorRegister` 表示。
- **整块拷贝**：release 产物里 `operand(at:)` 有一次长度为 `0x480`（1152）的内存拷贝，之后才按下标取 72 字节。
- **拿不到 union 成员的地址**：`cs_detail` 里的 `aarch64` 在匿名 union 中，Swift 把它导入成计算属性，
  `MemoryLayout<cs_detail>.offset(of: \.aarch64)` 返回 `nil`，不能靠它算出数组地址。
- **小实验：怎么只读一个操作数，值不值得** —— 做法：release 下解 10 万条混合指令，各写法交替跑 21 轮取中位数，跑两次；
  结论：对元组按下标 `switch` 的纯 Swift 写法与加一个 C 辅助函数一样快，读全部操作数的额外开销从约 150 ns 降到
  约 60 ns，`operand(at:)` 的从约 36 ns 降到测不出，所以不加 C target；证据见下表，三种写法读出的操作数一致；
  分支 `spike/api-polish-7-1-operand-copy`（本地，未推送）。

  | 每条指令（中位数，第一次 / 第二次） | 现在 | `switch` | C 辅助函数 |
  |---|---|---|---|
  | 只解码，不读操作数 | 823 / 804 ns | — | — |
  | 读 `operands` | 976 / 954 ns | 876 / 863 ns | 872 / 864 ns |
  | 逐个 `operand(at:)` | 859 / 840 ns | 832 / 807 ns | 821 / 807 ns |

- **注释为什么重复**：生成器用 `-fparse-all-comments` 让 libclang 收普通注释。clang 找一个声明前面的注释时，只在中间
  遇到 `;`、`{`、`}`、`#`、`@` 才停（`clang/lib/AST/ASTContext.cpp:313`），枚举常量之间只隔逗号，所以一段注释会挂到
  它后面的每一个常量上，直到出现下一段注释。
- **CI 环境**：仓库是公开的，Actions 已启用、还没有工作流。GitHub 的 `macos-26` 镜像（2026-12-15 版）默认
  Xcode 26.6，没有 Xcode 27。capstone 与 swift-clang 两个依赖都是公开仓库。
- **分支现状**：`main` 是 `next` 的祖先，落后 33 个提交，7.0.0 不在其中；7.0.0 之后 `next` 上有 9 个提交没发版，
  包括别名常量（`AArch64Reg.x29` 等）从 `Int` 改为枚举类型的修复。

## 提议方案

1. **寄存器属性。** 给 `AArch64Reg` 加四个只读属性：通用寄存器编号、向量寄存器编号、位宽、完整寄存器。编号按寄存器
   类别分成两个属性，不属于该类就是 `nil`，`d7` 不会被当成 `x7`。规则：
   - `sp`、`wsp`、`xzr`、`wzr` 没有通用寄存器编号：指令编码里它们共用 31，给出 31 分不清是哪一个。
   - `z` 寄存器有向量编号，没有位宽：它和同号的 `q` 是同一个物理寄存器，但宽度由处理器决定。
   - 完整寄存器把 `w` 归到 `x`、`wsp` 归到 `sp`、`wzr` 归到 `xzr`、`b` / `h` / `s` / `d` 归到 `q`，其余返回自己。
   - 多寄存器组合（`x0X1`）、谓词、系统寄存器的编号与位宽都是 `nil`。
2. **只读要的那个操作数。** 视图内部按下标取元组的一个元素，`operand(at:)` 与 `operands` 都改走这里。快照由
   `operands` 构造，一并受益。
3. **注释必须紧挨着常量。** 生成器只保留两种注释：写在常量同一行后面的，以及结束于常量上一行的；同时丢掉
   `generated content` 与 `clang-format` 标记行。架构表用同一条规则。重新生成全部枚举，只有注释变化。
4. **删除 `Sources/Ccapstone/`。**
5. **CI。** 推送或提 PR 到 `main`、`next` 时，在 Xcode 26.6 上跑五项：默认测试、`AARCH64,SH` 测试、全部架构编译、
   生成文件是否过期、示例工具的测试。五项是同一个任务里的五步，前面失败后面照跑。推送在维护者 MacBook 的自建 runner
   上跑，PR 在 GitHub 的机器上跑：仓库是公开的，谁都能提 PR，外人的代码不进自己的机器；外部贡献者的 PR 还要先经批准才跑。
6. **发 7.1.0**，并把 `main` 快进到 `next`。推送、打 tag 之前各自再确认。

**没问就定的假设**：

- 寄存器属性手写，不交给生成器：分类规则头文件里没有。测试按头文件里的寄存器名逐个核对，capstone 升级后原始值
  不再连续时会失败。
- CI 只用 Xcode 26.6，也就是最低支持的版本；Swift 6.4 由本机验证，等镜像提供 Xcode 27 再加。

### 非目标

- 会破坏现有写法的改动，见「后续项」：它们要三个下游一起改，留给 8.0。
- 不改三个下游：现有代码照常能编，换用新属性由各仓库自己安排。
- 不加谓词寄存器（`p`、`pn`）编号：没有下游需要。
- 不加常驻的基准测试 target：沿用 0003 的决定。

## 改动地图

| 文件 / 类型 | 动作 | 改什么 | 为什么 | 步骤 |
|---|---|---|---|---|
| `Sources/Capstone/AArch64+InstructionView.swift` · `InstructionView` | 修改 | 新增内部的 `capstoneOperand(at:)`；`operand(at:)`、`operands` 改走它 | 去掉 1152 字节的整块拷贝 | 1 |
| `Tests/CapstoneTests/OperandReadingTests.swift` | 新增 | 手工填好 16 个操作数的 `cs_detail`，核对每个下标 | 没有真实指令能用到全部 16 个位置，`switch` 写错一行看不出来 | 1 |
| `Package.swift` · `CapstoneTests` | 修改 | 测试 target 加 `Ccapstone` 依赖 | 上一行要构造 C 结构体 | 1 |
| `Sources/Capstone/AArch64Register.swift` · `AArch64Reg` | 新增 | 四个公开属性 | 取代三个下游的手写换算 | 2 |
| `Tests/CapstoneTests/AArch64RegisterTests.swift` | 新增 | 按寄存器名逐个核对四个属性 | 守住原始值连续这个前提 | 2 |
| `Sources/CapstoneEnumsGenerator/CapstoneEnumsGenerator.swift` | 修改 | 新增 `documentation(for:in:)`，两处取常量注释的地方改用它 | 注释只留给紧挨着的常量 | 3 |
| `Tests/CapstoneEnumsGeneratorTests/CapstoneEnumsGeneratorTests.swift` | 修改 | 新增注释归属的用例 | 先红后绿 | 3 |
| `Sources/Capstone/*Enums.swift` | 修改 | 重新生成，23 个文件里 15 个有变化 | 只有注释变化；架构表用同一条规则，结果不变 | 3 |
| `Sources/Ccapstone/` | 删除 | 两个文件 | 没有 target 引用 | 4 |
| `.github/workflows/ci.yml` | 新增 | 五项检查 | 手动检查会漏 | 5 |
| `README.md` | 修改 | 用法里加寄存器属性；`--check` 一段改为「CI 会运行」 | 与现状一致 | 2、5 |
| `AGENTS.md` | 修改 | 写明 CI 跑哪几项 | 同上 | 5 |
| `Sources/Capstone/Capstone.docc/Capstone.md` | 修改 | AArch64 主题里列出 `AArch64Reg` | 新属性在文档里找得到 | 2 |
| `Documentations/Internal/Disassembler.md` | 修改 | 记下为什么用 `switch` 读元组、为什么拿不到地址 | 代码里看不出原因 | 1 |
| `Documentations/Internal/CodeGeneration.md` | 修改 | 注释归属的规则与 clang 的行为；删掉「没有 CI」 | 同上 | 3、5 |
| `Documentations/Internal/ReviewVerdicts.md` | 修改 | 登记 bpf.h 那条不修的注释 | 之后的审查不再重报 | 3 |

## 架构图

改了什么：

```text
  swift-capstone/
+   .github/workflows/ci.yml             five checks, Xcode 26.6, pushes on the MacBook
    Sources/
      Capstone/
~       AArch64+InstructionView.swift    reads one operand, not the whole array
+       AArch64Register.swift            number, bit width, full-width register
~       *Enums.swift                     regenerated, 20,759 comment lines gone
      CapstoneEnumsGenerator/
~       CapstoneEnumsGenerator.swift     a comment belongs to the constant next to it
-     Ccapstone/                         no target uses it
    Tests/
      CapstoneTests/
+       OperandReadingTests.swift        all 16 slots
+       AArch64RegisterTests.swift       every register by its header name
```

读一个操作数的数据流：

```text
before  operand(at: 2)
          cs_detail.aarch64.operands  --copy 1152 bytes-->  stack  --copy 72 bytes-->  Operand

after   operand(at: 2)
          capstoneOperand(at: 2)
            cs_detail.aarch64.operands.2  --copy 72 bytes-->  Operand
```

## 界面原型图

无：库与命令行工具，不涉及界面。

## 详细设计

### 寄存器属性

```swift
extension AArch64Reg {
    /// The number of a general-purpose register: 5 for both `x5` and `w5`, 29 for
    /// `fp` and 30 for `lr`.
    ///
    /// `nil` for every other register. That includes the stack pointer and the zero
    /// register, which instructions both encode as 31.
    public var generalPurposeNumber: Int? { get }

    /// The number of a vector register: 7 for `b7`, `h7`, `s7`, `d7`, `q7` and `z7`,
    /// which share one physical register.
    ///
    /// `nil` for every other register.
    public var vectorNumber: Int? { get }

    /// The width of the register in bits: 32 for `w5`, 64 for `x5` and `sp`, 128 for
    /// `q7`.
    ///
    /// `nil` when the register has no fixed width, as the scalable `z7` does not, or
    /// is not a general-purpose, stack pointer, zero or floating-point register.
    public var bitWidth: Int? { get }

    /// The register this one is the low part of: `x5` for `w5`, `sp` for `wsp`,
    /// `xzr` for `wzr` and `q7` for `s7`. The register itself when it is not part of
    /// a wider one of fixed width.
    public var fullWidth: AArch64Reg { get }
}
```

调用点，取自 MachOSwiftSection 现有的 `thunkRegister(from:)`：

```swift
switch register.fullWidth {
case .sp: return .stackPointer
case .xzr: return .zeroRegister
default: return register.generalPurposeNumber.map(ThunkRegister.init(number:))
}
```

四个属性共用一个私有方法 `offset(from:through:) -> Int?`：原始值落在两个寄存器之间时返回与前者的差，否则 `nil`。

### 读一个操作数

```swift
/// capstone's struct for the operand at `index`, which must be less than
/// `operandCount`.
///
/// A switch over the array's elements, which Swift imports as a tuple: indexing
/// the array as a whole copies all sixteen first, 1152 bytes, and there is no
/// pointing into it, since `aarch64` is a member of an anonymous union and those
/// are imported as computed properties.
private func capstoneOperand(at index: Int) -> cs_aarch64_op
```

16 个分支各读 `details.pointee.aarch64.operands.<index>`，`default` 触发 `preconditionFailure`。`operandCount` 的上限仍按
C 数组的实际大小算；capstone 改小数组时编译失败，改大时由 `OperandReadingTests` 里「容量是 16」的断言报出来。

### 注释归属

```swift
/// The comment that documents `constant`, or `nil` when it has none of its own.
///
/// libclang gives a comment to every constant after it, up to the next comment:
/// it stops looking only at characters such as `;` and `{`, and nothing but commas
/// separates constants. So one counts as the constant's own only when it starts on
/// the line the constant ends on, or ends on the line above it.
func documentation(for constant: some Cursor, in headerLines: [Substring]) -> String?
```

位置用 `constant.range` 的起止行号，与 `rawComment` 的首行、末行比对头文件原文；通过后照旧优先取 `briefComment`。

### CI

```yaml
name: CI

on:
  push:
    branches: [main, next]
  pull_request:
    branches: [main, next]
  workflow_dispatch:

permissions:
  contents: read

# One machine runs every push, so a newer push replaces an older one.
concurrency:
  group: ci-${{ github.ref }}
  cancel-in-progress: true

jobs:
  # One job rather than one per check: each job has to be assigned to a runner, which is what
  # goes wrong here, and the checks share what they build.
  check:
    name: Check
    # Pushes run on a self-hosted runner, the maintainer's MacBook Pro, registered to this
    # repository with the label capstone-ci: on 2026-12-22 GitHub's macos-26 image left two of
    # five jobs unassigned through six attempts. A job queues while the MacBook is asleep.
    # Pull requests stay on GitHub's machines, since anyone can open one with code of their own.
    runs-on: ${{ github.event_name == 'pull_request' && 'macos-26' || 'capstone-ci' }}
    timeout-minutes: 45
    env:
      # The oldest Xcode the package supports, chosen without xcode-select: that needs sudo, and
      # would change the MacBook's own selection.
      DEVELOPER_DIR: ${{ github.event_name == 'pull_request' && '/Applications/Xcode_26.6.app' || '/Applications/Xcode-26.6.0.app' }}/Contents/Developer
      # The MacBook has git access of its own. Read none of its configuration and never prompt,
      # so the dependencies have to resolve as they do for anyone.
      GIT_CONFIG_NOSYSTEM: '1'
      GIT_CONFIG_GLOBAL: /dev/null
      GIT_TERMINAL_PROMPT: '0'
    steps:
      - uses: actions/checkout@v7
        with:
          persist-credentials: false
          # It would write to the global git configuration, which is /dev/null here.
          set-safe-directory: false
      - run: swift --version

      # Each check runs whether or not the ones before it passed.
      - name: Tests
        if: ${{ !cancelled() }}
        run: swift test
      # The only configuration with an architecture compiled in that has no Swift wrapper.
      - name: Tests with SH compiled in
        if: ${{ !cancelled() }}
        run: swift test --traits AARCH64,SH
      - name: Every architecture compiles
        if: ${{ !cancelled() }}
        run: swift build --enable-all-traits --build-tests
      # Package.resolved is not checked in, so this checks against the newest capstone the
      # manifest allows, and fails when its headers have moved on.
      - name: Generated files are current
        if: ${{ !cancelled() }}
        run: |
          swift package resolve
          swift run capstone-enums-generator \
            --include .build/checkouts/capstone/include/capstone \
            --output Sources/Capstone --check
      - name: Example
        if: ${{ !cancelled() }}
        run: swift test --package-path Examples/cstool
```

`Package.resolved` 不进 git，所以 CI 总用满足 `from:` 的最新 capstone：fork 发了新版而枚举没重新生成时，第四项会报红。

## 影响

### 源码兼容性（source compatibility）

纯新增。随这一版发出的 0004 里有一处类型变化：别名常量（`AArch64Reg.x29` 等）由 `Int` 改为所属枚举，当时已按缺陷
修复处理。

### 下游影响

MachOSwiftSection、swift-decompiler、swift-disassembler 不用改代码，更新依赖即可。三处手写换算可以各自换成新属性；
swift-decompiler 的寄存器身份用 `fullWidth` 就能表达，不必再处理字符串。

### 文档与示例

Release note 写两句：`AArch64Reg` 能给出编号、位宽与完整寄存器；`x29`、`x30` 等别名现在是寄存器，不再是整数。

## 落地步骤

1. **只读要的那个操作数** —— 改动地图里标 1 的四行
   - 依赖：无
   - 行为：每个下标读到自己位置上的操作数，16 个位置都对；`operands` 与逐个 `operand(at:)` 的结果一致；下标越界仍然
     trap；数据条目仍然没有操作数
   - 验收：`swift test --filter "OperandReadingTests|AArch64Tests|SnapshotTests"` → 退出码 0；对 release 产物
     `AArch64+InstructionView.o` 跑 `otool -tV`，`operand(at:)` 里不再有长度 `0x480` 的拷贝；实验分支的基准程序接到
     新代码上重跑 → 读 `operands` 的中位数不高于 900 ns（同一台机器）
   - 证据：（完成）测试退出码 0，故意写错 `case 11` 时两条用例失败；目标文件里 `#0x480` 出现 0 次，`operand(at:)` 的
     栈帧由 1232 降到 112 字节；读 `operands` 中位数三次为 893 / 912 / 893 ns；912 那次只解码也慢了约 20 ns，同轮 7.0.0 是 996 ns，按相对差距接受
2. **寄存器属性** —— 标 2 的行
   - 依赖：无
   - 行为：`x5` 与 `w5` 都是 5 号；`fp` 是 29、`lr` 是 30；`sp` 与零寄存器没有编号；`d7` 只有向量编号；`z7` 有编号没有
     位宽；`w5` 的完整寄存器是 `x5`、`s7` 的是 `q7`；`x0X1`、`p0`、`nzcv` 都没有编号与位宽
   - 验收：`swift test --filter AArch64RegisterTests` → 退出码 0，用例遍历全部 704 个原始值
   - 证据：（完成）退出码 0，全部寄存器按头文件里的名字核对过
3. **注释归属** —— 标 3 的行
   - 依赖：无
   - 行为：同行注释归本常量；上一行的注释只归紧跟的那个常量；隔了空行的不算；标记行一律不要
   - 验收：新用例先在旧代码上失败、再通过；`capstone-enums-generator … --check` 退出码 0；
     `grep -E 'clang-format|generated content' Sources/Capstone/*Enums.swift` 无输出；重新生成的差异里除 `///` 行外
     没有别的改动
   - 证据：（完成）新用例在旧生成器上失败、改后通过，`--check` 退出码 0；生成物净删 20,759 行，全是 `///` 行；标记行剩 0，
     注释剩 2,440 行；sh.h 原先整体错位一格的注释一并去掉
4. **删除 `Sources/Ccapstone/`**
   - 依赖：无
   - 行为：构建与测试不受影响
   - 验收：`swift build --enable-all-traits --build-tests` → 退出码 0
   - 证据：（完成）Xcode 26.6 与 27.2 上退出码都是 0
5. **CI** —— 标 5 的行
   - 依赖：步骤 3（否则「生成文件是否过期」一上来就报红）
   - 行为：一项失败不影响其余；任何一项非零退出就报红
   - 验收：五条命令先在本机用 Xcode 26.6 各跑一遍 → 退出码都是 0；推送 `next` 后 `gh run watch` → 五项全绿
   - 证据：（完成）五条命令在本机 Xcode 26.6 上退出码都是 0；推送 `next` 后五项在 MacBook 的 runner 上全绿；合成一个任务后一次通过，整轮 1 分 37 秒

C1. **检查点：整包可发版** —— 依赖：步骤 1–5
   - 验收：Xcode 27.2 与 26.6 各跑默认测试、`AARCH64,SH` 测试、全 trait 编译 → 退出码都是 0；27.2 下项目源码零警告；
     `CAPSTONE_OTOOL_AGREEMENT=1 swift test --filter OtoolAgreementTests` → 退出码 0，地址操作数差异为 0
   - 证据：（完成）两个 Xcode 上三项退出码都是 0，27.2 下项目源码零警告；otool 对比退出码 0，8 个样本共 2,486,580 个
     地址操作数，差异 0

6. **发 7.1.0** —— 不改代码
   - 依赖：C1；推送、快进 `main`、打 tag 前各自由用户确认
   - 行为：`main` 与 `next` 指向同一提交；7.1.0 能被 `from: "7.0.0"` 的下游解析到
   - 验收：`git rev-parse origin/main origin/next` 两行相同；`gh release view 7.1.0` 或 tag 存在；swift-disassembler 用
     7.1.0 编译 → 退出码 0
   - 证据：（部分完成，2026-12-22）tag `v7.1.0` 已推送，依赖下限提到 capstone 6.0.102；`main` 还没快进，等用户确认

## 实测结果

最终验证：Xcode 27.2（Swift 6.4.2）与 26.6（Swift 6.3.3）各跑默认测试、`AARCH64,SH` 测试（都是 80 个）与全 trait
编译，生成器 `--check`、示例工具 4 个测试、otool 整镜像对比，退出码全部为 0。

性能：release，10 万条指令，7.0.0 与新代码的基准程序交替各跑两轮，每轮取 21 次的中位数；机器负载约 12。

| 每条指令 | 7.0.0（第一轮 / 第二轮） | 新代码（第一轮 / 第二轮） |
|---|---|---|
| 只解码，不读操作数 | 834 / 824 ns | 853 / 832 ns |
| 读 `operands` | 996 / 990 ns | 912 / 893 ns |
| 逐个 `operand(at:)` | 875 / 859 ns | 883 / 855 ns |
| `decode` 出快照 | 1602 / 1583 ns | 1540 / 1486 ns |

- `operands` 快约 10%，快照快约 5%。
- **逐个 `operand(at:)` 没有量出改善**，与小实验里的约 4% 不符：1152 字节的拷贝确实没有了，但它本来就只占二三十纳秒，
  和机器波动相当。
- 重新生成时发现 sh.h 的注释原先整体错挂了一格，例如 `ShOpMem.regInd` 的说明写着 “Invalid”，一并去掉。

CI：推送 `next` 触发的五项在 MacBook 的 runner 上全部通过。「全部架构编译」第一次没被接走，重试才过：MacBook 连 GitHub Actions 服务的请求偶尔挂满 100 秒，接任务超时就会被取消。五项合成一个任务后一次通过，整轮 1 分 37 秒。PR 走的 GitHub 机器那条路没有验证，还没有 PR 触发过它。

## 后续项

- 把 `main` 快进到 `next`（落地步骤 6 剩下的一半），由用户另行决定。

以下都会破坏现有写法，要三个下游一起改，留给 8.0，另写提案：

- 操作数的值改成带值的枚举，一个 `switch` 就能取值，取代现在的类型擦除属性 `value`。
- `AArch64.Operand` 与 `AArch64.Instruction` 支持 `==`，要先把操作数里的 C 结构体换成 Swift 值；DocC 文章里「可以比较」
  的说法届时才成立。
- `Memory.base`、`MatrixOperand.sliceRegister` 等在没有寄存器时返回 `nil`，不再给 `.invalid`。swift-decompiler 的
  `ARM64CapstoneLifter` 没有判断它，`ldr x0, <label>` 可能被当成读了一个真寄存器（只看了代码，未实跑）。
- 移位量区分数字与寄存器：按寄存器移位时，现在的 `shift.value` 里是寄存器的原始值。
- 删掉枚举里的 `ending`：它是 C 头文件的结尾标记，不是真实取值。

## 决策日志

| 日期 | 变更 | 说明 |
|------|------|------|
| 2026-12-22 | Created as Draft | 审查 7.0.0 之后还能优化与更符合 Swift 习惯的地方；语言特性一侧没有剩余，可改的在 API 形状与工程上 |
| 2026-12-22 | 先做不破坏的一批发 7.1，破坏性的留给 8.0 | 用户选定：下游不用改，还能带出没发版的修复 |
| 2026-12-22 | 可选工序：用了小实验、带验收，没用独立方案对比 | 用户选定 |
| 2026-12-22 | 寄存器用几个独立属性，不用带值的枚举 | 用户选定：以后加属性不影响调用方；枚举加一类就会让下游的 `switch` 编不过 |
| 2026-12-22 | 读操作数用纯 Swift 的 `switch`，不加 C 辅助 target | 小实验里两者一样快，少一个 target |
| 2026-12-22 | 注释按「紧挨着常量」判断，不列标记文字的黑名单 | 重复挂接是 clang 的规则造成的，黑名单去不掉重复的小节标题 |
| 2026-12-22 | 发版时把 `main` 快进到 `next` | 用户选定：GitHub 首页现在显示的还是 7.0.0 之前的内容 |
| 2026-12-22 | 不建与项目同名的常驻 worktree | 用户选定：`next` 已检出在仓库根目录 |
| 2026-12-22 | 值换行写的常量、sh.h 的 `/// <=` 不补注释 | libclang 不把它们算给本常量，补上要自己解析注释；前者不在生成的枚举里，后者只有十来条，原先还是错位的 |
| 2026-12-22 | bpf.h 小节标题并进上一个常量的注释，不修 | 与合法的换行续写写法相同，生成器分不出来；登记在已裁决清单 |
| 2026-12-22 | Draft → Accepted | 用户批准，开始实现；各步在当前会话里做，不交给 subagent |
| 2026-12-22 | 实现完成，待用户看过后收尾 | 步骤 1–5 与检查点完成；步骤 6 发版另行确认。文档判断：两份实现说明、README、AGENTS.md、DocC 首页已同批更新，不另写使用指南，没有新术语 |
| 2026-12-22 | 推送的 CI 改在 MacBook 自建 runner 上跑，PR 仍用 GitHub 的机器 | 用户选定：GitHub 的 `macos-26` 六轮重跑、近两小时仍有两项没分到机器；RuntimeViewer 已有同样做法 |
| 2026-12-22 | 五项检查合成一个任务依次跑；所有外部 PR 的 CI 先经批准 | 用户选定：每个任务都要向 GitHub 领一次，网络卡住就被取消，合成一个只领一次，还能共用编译结果；仓库公开又挂着自己的机器，PR 能改工作流文件 |
| 2026-12-22 | In Progress → Implemented，编号 0005 | 用户看过后收尾；各共享分支上的最大编号是 0004，加一 |
| 2026-12-22 | 发 7.1.0，与 capstone 6.0.102 配套 | 用户批准发版。capstone 6.0.102 新增 `tchangeb`、`tchangef`、`tenter`、`texit`，后面的指令编号随之顺移，7.0.0 不能配它用，所以两个版本紧挨着发，README 的对应表写明 |
