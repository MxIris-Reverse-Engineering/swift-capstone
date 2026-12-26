# 代码库体检账本

由 `audit-codebase` 维护。每轮体检先读它决定范围，跑完再更新。

## 模块表

| 模块 | 路径 | 源码行数 | 最近深审 | 深审时的提交 | 未结的严重问题 |
|------|------|---------|---------|-------------|---------------|
| Capstone | `Sources/Capstone/`（手写部分） | 1,385 | 2026-12-26 | `d0a7c9a` | 1 |
| CapstoneEnumsGenerator | `Sources/CapstoneEnumsGenerator/`、`Sources/capstone-enums-generator/`、`Plugins/` | 1,382 | 2026-12-26 | `d0a7c9a` | 1 |
| 清单与 CI | `Package.swift`、`.github/workflows/`、`.swiftlint.yml` | 301 | 2026-12-26 | `d0a7c9a` | 0 |
| cstool | `Examples/cstool/` | 287 | 2026-12-26 | `d0a7c9a` | 0 |
| 测试 | `Tests/` | 2,492 | 2026-12-26 | `d0a7c9a` | 0 |

**不审**：`Sources/Capstone/*Enums.swift`、`Sources/Capstone/Architecture+Generated.swift`、`Sources/Capstone/AArch64+Operands.swift`（生成代码，出错算生成器的问题）；`.build/`、`.worktrees/`（依赖与构建产物）；`Documentations/Evolutions/`（历史提案）。

## 规则检查式

检查式的公共部分：`H` 是 `-g '*.swift' -g '!*Enums.swift' -g '!Architecture+Generated.swift' -g '!AArch64+Operands.swift'`，`D` 是 `Sources Plugins Examples Tests Package.swift`。在仓库根目录运行，按行计数。

| 规则 | 来源 | 检查式 | 2026-12-26 |
|------|------|--------|-----------|
| 不用 `print` 打日志 | 全局指令「编码风格」 | `rg -n '\bprint\(' $H $D` | 5（都是命令行输出或文档示例，不算违反） |
| 标识符不缩写、不截断 | 全局指令「编码风格」 | 见下方 R2 | 37 |
| 不用单字母泛型参数 | 全局指令「编码风格」 | `rg -n '<\s*[A-Z][A-Z]?\s*[,:>]' $H $D` | 0 |
| 代码注释用英文 | 全局指令「语言设置」 | `rg -n '\p{Han}' -g '*.swift' $D` | 0 |
| 测试用 swift-testing | `AGENTS.md`「Testing Guidelines」 | `rg -n 'import XCTest' -g '*.swift' $D` | 0 |
| `Capstone` 的文件都写 `internal import Ccapstone` | `AGENTS.md`「Coding Style」 | `rg -n '^\s*(@testable\s+\|public\s+)?import Ccapstone' -g '*.swift' Sources/Capstone` | 0 |
| 生成文件带 `AUTO-GENERATED` 头 | `AGENTS.md`「Project Structure」 | `rg --files-without-match 'AUTO-GENERATED' Sources/Capstone -g '*Enums.swift' -g '*Generated.swift' -g '*+Operands.swift'` | 0 |
| 文档不照录原话 | 全局指令「文档维护」 | `rg -n '用户原话\|用户：「\|用户说' Documentations -g '!Reviews'` | 0 |
| SwiftLint（只算本仓库文件） | `.swiftlint.yml` | `swiftlint lint --quiet`，去掉 `.build/` 与 `.worktrees/` 指向的 capstone 仓库 | 56（其中 `trailing_comma` 43） |

表格里的 `\|` 是 Markdown 转义，运行时写成 `|`。R2 的检查式：

```bash
rg -n '\b(let|var|func|struct|class|enum|case|for)\s+(\w*(Config|Dir|Err|Decl)|args|env|temp\w*|lhs\w*|rhs\w*|alt[A-Z]\w*|info|idx|ptr|len|buf|ctx)\b' $H $D
```

只保留最近 6 轮的计数列。规则改了就新增一行；旧行保留到计数归零或规则作废，作废时在「规则」栏注明。

## 运行记录

| 日期 | 分支 | 提交 | 范围 | 严重 bug | 结构类 | 报告 |
|------|------|------|------|---------|--------|------|
| 2026-12-26 | `next` | `d0a7c9a` | 首次体检：改动集 44 个文件，全部 5 个模块 | 5，另有较轻的 5（1 待确认） | 23 | [CodebaseAudit20261226.md](CodebaseAudit20261226.md) |
