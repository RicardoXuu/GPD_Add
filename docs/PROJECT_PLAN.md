# GPD Figure Revision Project Plan

## 0. Governance Entry Files

新对话启动时，仓库级读取顺序固定为：

1. `AGENT.md`
2. `MEMORY.md`
3. `docs/PROJECT_PLAN.md`
4. `docs/RUNTIME_SPEC.md`
5. `docs/AI_CHANGELOG.md`
6. `docs/GIT_PUSH_LOG.md`
7. 与当前任务相关的 `docs/designs/Fig_*.md`

其中：

- `AGENT.md` 负责定义跨会话工作规则、日志边界和 skill 触发方式。
- `MEMORY.md` 只保留稳定风格，不记录临时任务状态。
- 本文件继续作为跨主图层面的目标、优先级和参考主线合同。

## 1. Project Objective

本项目服务于方法学加资源类稿件 `A gene program dictionary of human cells` 的修稿与图表重构。

核心目标不是重写算法，而是把现有结果体系提升到更高水平期刊可接受的标准，重点包括：

- 主图表达质量显著提升，达到接近 Nature 系列期刊的视觉与叙事标准。
- 每张主图都具备更强的参数可追溯性、统计可追溯性和可重画性。
- 图与文之间的逻辑链条更清晰，使 `gene program dictionary` 的资源价值和方法学价值同时被看懂。

## 2. Review-Derived Formal Requirements

此前的深度审稿与改图讨论，只有在被提炼进正式合同层后才算真正纳入项目。当前项目已经固定吸收的有效结论如下：

- 需要统一全文视觉语法，而不是每张图单独找风格。
- 需要把“结果清单图”升级成“结构化结论图”。
- 需要显式暴露关键参数、阈值、输入数据来源和统计口径。
- 需要为每张主图准备可重画的数据表和脚本，而不是只保留最终图片。
- 需要优先处理审稿人最容易判定为 `unreadable / not interpretable` 的高风险 panel。
- 需要逐个 Results 小节、逐张主图、逐个关键统计假设建立“结论—方法—证据”的证据链，而不是只做视觉修饰。
- 需要把复现性与资源交付视为与图面质量同级的硬约束：资源型图必须考虑可下载表、可追溯统计输出、以及必要时的 HTML 或 browser 草稿。
- 需要优先用更可读的统计图替代低信息效率的复杂图形，例如压缩 circos、彩虹堆叠和大而无当的 legend，把主图聚焦到结论最需要的 Top-N 结构。
- Figure 5 的正式判断已经固定：其核心任务不是堆显著性列表，而是展示 GWAS trait 到 gene program 再到 cell type implication 的收敛结构，因此 panel 排序、Top-N 截断、grouping、空行保留和 summary 视图都属于设计逻辑的一部分，不只是美化层选择。

这些要求现在已经由 `AGENT.md`、`MEMORY.md`、`docs/RUNTIME_SPEC.md` 和 `docs/designs/Fig_*.md` 承接。后续新会话不应再依赖任何私有 chat 记录来理解项目方向。

## 3. 参考文献主线纠偏

早先对话里有一个错误参考方向：本轮项目 **不以**
`Single-Cell Network Analysis Reveals Cell-Type-Specific Pathology Following Retinal Detachment`
作为核心对标对象。

本项目后续的方法学和图形设计学习主线，固定为下面两篇：

1. `SingleCellGGM enables gene expression program identification from single-cell transcriptomes and facilitates universal cell label transfer`
2. `SpacGPA: annotating spatial transcriptomes through de novo interpretable gene programs`

本项目应重点学习和吸收的不是它们的所有细节，而是下面这些方向：

- 从 `SingleCellGGM` 学习：
  - 基于单细胞转录组识别可解释 gene programs 的资源化表达方式。
  - program 作为注释与 label transfer 单位的叙事方式。
  - hub genes / marker genes / cross-dataset transfer 的可解释可视化方式。
- 从 `SpacGPA` 学习：
  - 以 gene program 作为空间注释核心特征的图形组织方式。
  - 从 program 到空间 domain 的中间步骤可视化。
  - 复杂空间结果如何压缩为可解释、可阅读的 panel 组合。

## 4. 全局整改原则

- 目标是做出“高信息密度但仍然一眼能读懂”的图，而不是更复杂的图。
- 统一字体、线宽、色标、点大小映射、分类排序和注释风格。
- 避免彩虹色堆叠、超长 legend、难以打印的 circos 过度使用。
- 主图尽量只保留支持主结论所必需的信息，长尾类别和完整矩阵转入补图或表格。
- 每张主图都应能拆解为：
  - 面向主文的结论图
  - 面向复现的源数据表
  - 面向审核的统计输出表

## 5. 代码与目录策略

- 之后的新增脚本统一落在 `src/Add_26/Fig_1` 到 `src/Add_26/Fig_6`。
- 旧脚本保留在 `src/Fig_*` 与 `src/old/` 作为参考，不作为本轮新增代码主入口。
- 共享但重复出现的轻量辅助函数，可谨慎放入 `src/Add_26` 下的局部 helper 脚本，但要避免形成过度封装的框架。
- 输出图放在 `figures/`，图源数据或统计表放在 `results/`，说明性文档放在 `docs/` 或 `reports/`。

### 5.1 Website Expansion Boundary

- 基于 Fig 6 原型扩展出来的多页面网站，不再继续堆叠在 `src/Add_26/Fig_6/browser` 内实现。
- 新的网站工程统一落在仓库根目录 `web_design/`，并维持独立的：
  - 前端 `site/`
  - 后端 `backend/`
  - 文档 `docs/`
  - 数据 `data/`
  - 归档 `archive/`
  - 打包脚本 `scripts/`
- `src/Add_26/Fig_6` 保留为 Fig 6 论文资源浏览器与其数据构建链，不作为多页面网站的唯一主入口。

## 6. Detailed Design Docs

为降低后续 AI 对话的启动成本，当前项目新增一层设计规格文档：

- `docs/designs/Fig_1.md`
- `docs/designs/Fig_2.md`
- `docs/designs/Fig_3.md`
- `docs/designs/Fig_4.md`
- `docs/designs/Fig_5.md`
- `docs/designs/Fig_6.md`

这些文件是每张主图的详细更新目标、panel 级判断、代码落地方案、源数据表计划和验证清单的真源。

使用规则：

- 进入某张主图整改前，先读取对应的 `docs/designs/Fig_*.md`。
- 若设计与实现发生偏移，优先更新设计文档，再更新代码。
- `docs/PROJECT_PLAN.md` 只保存跨图共识和优先级，不重复承载所有 panel 细节。

## 7. Figure-Level Redesign Targets

### Figure 1

- 科学定位：建立全稿第一印象，说明 GPD 的构建流程、资源覆盖面和 program 之间的整体结构。
- 关键子目标：
  - 把 workflow 从示意图升级为带关键参数和判定节点的可追溯流程图。
  - 把器官贡献展示从人体剪影改为更适合比较的排序统计图。
  - 重构 top100 program 相似度图，突出类别边界、排序规则和 immune 放大区的代表性 program。
- 改进重要性：`High`
- 代码设计难度：`Medium`
- 推荐落地：`src/Add_26/Fig_1`

### Figure 2

- 科学定位：证明稀有细胞 program，尤其是 pDC program，在跨数据集场景下仍具可重复性和可解释的 hub gene 结构。
- 关键子目标：
  - 提升 Program M19 网络 panel 的拓扑可读性，减少基因标签遮挡。
  - 统一多数据集 UMAP 的色标与高亮逻辑，避免错误视觉比较。
  - 将难读的 circos 改写为更审稿友好的 hub gene 条形图或棒棒糖图。
  - 让组织来源展示更像组成比较，而不是颜色堆叠噪声。
- 改进重要性：`High`
- 代码设计难度：`Low-Medium`
- 推荐落地：`src/Add_26/Fig_2`

### Figure 3

- 科学定位：展示内皮细胞 programs 的层级结构，包括通用 program、组织特异 program、肿瘤相关 program 及疾病来源。
- 关键子目标：
  - 让 EC 相似度矩阵的排序规则和块状结构更清楚。
  - 把多个 circos panel 压缩成更可读的 hub gene 统计图。
  - 对疾病来源做系统级聚合，减少类别爆炸。
  - 把 general / tissue-specific / tumor EC 的叙事闭环做得更明确。
- 改进重要性：`High`
- 代码设计难度：`Medium`
- 推荐落地：`src/Add_26/Fig_3`

### Figure 4

- 科学定位：证明参考 gene programs 可用于 CRC Visium HD 的空间注释，并进一步解释肿瘤域和 TME 域。
- 关键子目标：
  - 在图中补足从 CRC 数据到 65 programs 再到 42 domains 的中间计算流程。
  - 解决 42 个 domain 彩虹色不可读的问题，建立结构级 domain 展示。
  - 重构 domain × program 矩阵，只保留主文必须信息，完整矩阵转补充结果。
  - 在 tumor / TME panel 中加入一致的空间引导、轮廓和标签体系。
- 改进重要性：`Very High`
- 代码设计难度：`High`
- 推荐落地：`src/Add_26/Fig_4`

### Figure 5

- 科学定位：把 GWAS trait 与 gene programs 的富集关系从“显著性点清单”提升为“遗传信号向细胞类型/程序收敛的结构化地图”。
- 关键子目标：
  - 在 workflow panel 中明确 variant-to-gene、program gene set、背景集、统计检验和多重校正。
  - 统一所有 bubble panel 的色标、点大小映射和排序规则。
  - 对 Brain / psychiatric traits 相关 panel 进行结构性重做，优先考虑聚类热图或 trait-program 二部网络。
  - 新增 cell type 层面的 summary panel，形成全图总结。
- 改进重要性：`Critical`
- 代码设计难度：`High`
- 推荐落地：`src/Add_26/Fig_5`

### Figure 6

- 科学定位：把 GPD 从“论文里的结果集合”升级为可查询、可浏览、可示例化演示的资源入口，直接支撑资源稿的可用性主张。
- 关键子目标：
  - 将 program 与 module 的核心元数据整理成可交互浏览的数据层，而不是只保留静态表。
  - 让用户可通过 `program ID / gene / cell type or tissue` 三类入口快速定位相关 programs，并且检索规则要足够严格，避免宽松 substring 误命中。
  - 在详情层同时暴露 program 注释、hub genes、加权基因图示、组织覆盖条形图和代表性 modules。
  - 设计 stored annotation 与 live annotation 双通道，使前 100 个 program 的批量解释与用户自带 API 的实时解释都能进入同一浏览器。
  - 将浏览器依赖数据、注释存储和部署包整理到专用目录结构，便于打包与在线部署。
- 改进重要性：`High`
- 代码设计难度：`Medium-High`
- 推荐落地：`src/Add_26/Fig_6`

## 8. 优先级排序

建议后续实际执行顺序如下：

1. `Fig 5`
2. `Fig 4`
3. `Fig 6`
4. `Fig 1`
5. `Fig 3`
6. `Fig 2`

排序依据：

- `Fig 5` 和 `Fig 4` 是当前最容易被审稿人直接判为“不易解释”的高风险主图。
- `Fig 6` 直接决定“resource paper 是否真的可被使用”，属于结果包装阶段的高价值交付。
- `Fig 1` 决定整篇资源稿的第一印象和方法学可信度。
- `Fig 3` 与 `Fig 2` 主要负责强化 program 的生物学解释和跨数据集复用价值。

## 9. 执行分期

### Phase 0: Governance

- 建立本项目的治理文档、AI 日志、Git 日志和本地 git skill。
- 明确 Add_26-first 的代码入口和 git 同步规则。

### Phase 1: Figure Audit

- 为 Fig 1 到 Fig 5 建立 panel 级输入、输出、参数和现有脚本索引。
- 明确哪些 panel 可以在旧代码上局部重写，哪些需要直接在 Add_26 中新建脚本。
- 为每张主图维护 `docs/designs/Fig_*.md` 作为执行前置规格。

### Phase 2: High-Risk Figure Redesign

- 先完成 Fig 5 与 Fig 4 的主结构重做。
- 同步形成对应的源数据表和统计表结构。

### Phase 3: Figure System Harmonization

- 完成 Fig 1 到 Fig 3 的统一设计。
- 建立跨图一致的配色、字体、标签、排序和 legend 规则。

### Phase 4: Resource Packaging

- 为每张主图补齐：
  - 生成脚本
  - 源数据表
  - 统计结果表
  - 必要时的交互或高清补充版本
- 以 `Fig 6` 为资源交付入口，补齐可直接打开的 program / module 浏览原型与示例查询界面。
- 让 `docs/designs/Fig_*.md` 与实际产出路径保持一致，供后续新 AI 会话快速接管。

### Phase 5: Website Expansion

- 以当前 Fig 6 浏览器为冻结基线，在 `web_design/` 中重构多页面网站。
- 首批页面固定为：
  - 首页
  - GPD 浏览与展示页
  - 上传表达矩阵并查看 program expression 页
  - GWAS program-trait 浏览页
- 页面之间必须共享导航、术语和跨页面 deep link。
- 上传表达矩阵的计算后端优先采用 Python，并显式管理上传、缓存、派生结果和导出目录。

## 10. Done Definition

本项目只有在以下条件同时满足时才算完成：

- 每张主图的新版代码都位于 `src/Add_26/Fig_*` 对应目录。
- 每张主图都具备至少一套可重画脚本和对应源数据表。
- 全文主图共享统一视觉语法，并达到高水平期刊可接受的可读性。
- 所有关键 panel 的参数、阈值、统计口径与输入来源都有清晰记录。
- `docs/designs/Fig_1.md` 到 `docs/designs/Fig_6.md` 与最终代码和输出目录保持同步。
- `docs/AI_CHANGELOG.md` 与 `docs/GIT_PUSH_LOG.md` 维持严格分工，不混用。
