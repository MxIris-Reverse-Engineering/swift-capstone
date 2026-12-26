# 文档索引

swift-capstone 的项目文档。每新增或重命名一份文档，都要在同一批次更新本索引 ——
没有登记在这里的文档等同于不存在。

面向调用方的公开文档不在此列：`README.md`，以及 DocC 文档目录 `Sources/Capstone/Capstone.docc`
（API 文档与「流式与快照」「从 6.x 迁移」两篇文章，英文）。

[术语表](Glossary.md)收录本项目特有的说法，例如「已适配 / 已编入」的区别。

## Evolutions

提案，一次实质性改动一份。索引与状态表见 [Evolutions/README.md](Evolutions/README.md)。

| 提案 | 状态 | 一句话 |
|------|------|--------|
| [0001 - 适配 capstone v6](Evolutions/0001-adapt-capstone-v6.md) | Implemented | 迁到 capstone v6，公开 API 改用 v6 命名，把架构表与操作数访问器交给生成器，AArch64 优先落地 |
| [0002 - 在现有 API 上补齐 v6 新增的指令信息](Evolutions/0002-expose-v6-instruction-information.md) | Implemented | 以纯新增方式暴露别名、非法标记、按真实指令填详情、前后变址写回、Apple 专有指令模式与 Sendable |
| [0003 - 用新 Swift 特性重写封装层](Evolutions/0003-rewrite-with-modern-swift.md) | Implemented | 按架构泛型的不可复制引擎 `Disassembler<AArch64>`，流式视图与 Sendable 快照两种结果，发 7.0.0 |
| [0004 - 重写之后的现代化收尾](Evolutions/0004-modernization-follow-up.md) | Implemented | 快照路径少两次堆分配、`internal import Ccapstone`、显式 `Sendable` 标注，修生成器的别名常量类型与参数检查 |
| [0005 - 7.1：寄存器属性、少拷贝的操作数读取与自动检查](Evolutions/0005-api-polish-7-1.md) | Implemented | `AArch64Reg` 给出编号、位宽与完整寄存器，读操作数不再整块拷贝，生成的枚举去掉噪音注释，加 CI，发 7.1.0 |

## Internal

面向维护者的记录。

| 文档 | 一句话 |
|------|--------|
| [实现说明：解码引擎](Internal/Disassembler.md) | `Disassembler` 的缓冲复用与嵌套解码、capstone 残留标志与 skipdata 偏移的处理、数据条目、`@safe` / `unsafe` 的边界、性能与已知降级 |
| [实现说明：代码生成](Internal/CodeGeneration.md) | 生成器生成什么、语义配置怎么写、各类报错的含义、适配下一个架构的步骤，以及与提案 0001 的差异 |
| [与 otool 整镜像对拍](Internal/OtoolAgreement.md) | 按需运行的 `OtoolAgreementTests` 怎么跑、样本、规整规则与差异类别、Capstone 在 detail 里放地址的位置，以及一次实跑的结果 |
| [代码审查已裁决清单](Internal/ReviewVerdicts.md) | 审查中判为误报、不修或推迟的发现及理由；每次审查先对照它 |

## Reviews

| 文档 | 一句话 |
|------|--------|
| [代码库体检账本](Reviews/CodebaseAudits/README.md) | 各轮全仓体检的模块表、规则计数与运行记录；每轮的报告由它索引，不在这里逐份登记 |
