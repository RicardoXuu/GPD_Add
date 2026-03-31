# Figure CO 1 Collaboration Improvement Report

## 1. Executive Summary

这份 notebook 的核心价值，不是再做一张“漂亮的 UMAP”，而是把 `program` 的可靠性拆回到 `module` 层面来检查：如果来自不同 network、不同 collection 的模块，在基因组成空间中仍然会稳定地汇聚到同一个 `program` 附近，那么这对 GPD 结构的可重复性是一个有力补充证据。

读完 [`data/human.GPD.umap/get_adata.ipynb`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/data/human.GPD.umap/get_adata.ipynb) 以及现有 [`Fig_1.md`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/docs/designs/Fig_1.md)、[`Fig_3.md`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/docs/designs/Fig_3.md)、[`Fig_4.md`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/docs/designs/Fig_4.md) 后，我的判断是：

- 这套分析思路是有价值的，尤其适合作为“结构可靠性 / cross-study recurrence”的补充证据。
- 它目前还是原型，不是可以直接进主文的最终 figure。
- 最大问题不在于“图不够美”，而在于相似度定义不够清楚、元数据清洗不充分、定量验证缺失、以及若干 panel 的图形语法还不够诚实。

一句话概括：

- 这本 notebook 已经证明“模块空间里确实存在 program-level structure”。
- 但它还没有充分证明“这个结构足够稳定、足够无偏、足够可解释，可以直接拿来做主图结论”。

## 2. Notebook Actually Does

### 2.1 It builds a module-by-gene reference space

notebook 首先定义了一个 `ggm_modules_to_adata()` 函数，将 `data/human.GPD.umap/networks/*.modules.txt` 全部读入并拼成一个 `AnnData` 对象。

这个对象的关键不是“细胞”，而是“模块”：

- 每个 `obs` 是一个 `network_module`，命名为 `N####_M#`
- 每个 `var` 是一个基因
- `X` 存的是该模块中每个基因的 `Degree`
- `layers["rank"]` 存的是对应基因在模块中的 `Rank`

也就是说，这里构造的是一个“module x gene”的稀疏矩阵，而不是单细胞表达矩阵。

之后 notebook 做了两步过滤：

- `sc.pp.filter_cells(adata, min_genes=15)`
- `sc.pp.filter_genes(adata, min_cells=1)`

这里的 `cell` 实际上是模块，因此第一步是在删除基因数小于 15 的模块。过滤后对象规模为：

- `90701` 个模块
- `41152` 个基因

这一步很重要，因为后面所有 UMAP 都是在“模块空间”而不是“program 均值空间”上完成的。

### 2.2 It maps program, category, tissue, dataset, and collection metadata

notebook 接着把多个外部表映射回模块：

- [`Pannetwork.modules.txt`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/data/human.GPD.umap/Pannetwork.modules.txt)
  - 将模块映射到 `program_id`
- [`Pannetwork.programs.categories.txt`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/data/human.GPD.umap/Pannetwork.programs.categories.txt)
  - 将 `program_id` 映射到 `category` 和 `program_tissue_origin`
- [`tissue.origins.txt`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/data/human.GPD.umap/tissue.origins.txt)
  - 将 `network` 映射到 `tissue`
- [`sample.origins.txt`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/data/human.GPD.umap/sample.origins.txt)
  - 将 `network` 映射到 `dataset`、`collection`、`sample_id`

映射完成后，模块元数据包含：

- `program_id`
- 简写后的 `program` 标签，如 `M0089 -> M89`
- `category`
- `program_tissue_origin`
- `tissue`
- `dataset`
- `collection`
- `sample_id`

### 2.3 It manually generates categorical color dictionaries

notebook 还手动为以下字段生成了颜色：

- `program_id`
- `dataset`
- `collection`

做法是 golden-angle 风格的 HSV 循环配色，然后把颜色列表写进 `adata.uns`。

这说明作者已经意识到 Scanpy 默认颜色在大类别数场景下不可靠，但现阶段这种颜色方案仍主要是“让图能画出来”，不是 publication-grade 配色方案。

## 3. What Figures It Proposes

这本 notebook 明确把若干输出对应到了现有图号语义。

| Notebook panel | 数据子集 | 邻域/距离 | 显示内容 | 想支持的结论 | 当前状态 |
| --- | --- | --- | --- | --- | --- |
| Figure 1D | Top 100 programs | `jaccard` | 模块按 `program` 着色并在图中标号 | Top programs 形成清晰结构 | 有用，但 head programs 偏重严重 |
| Figure 1E | 与 1D 同坐标 | 同上 | 按 `collection` 着色 | 不同研究来源的模块可以混合 | 只有视觉印象，没有定量证明 |
| Figure 2A | 与 1D 同坐标 | 同上 | 高亮 `M19` | 给 rare / specific program 一个定位图 | 可用作示意，但不是核心证据 |
| Figure 3A | 所有已分配 program 的模块 | `jaccard` | 按 `program_id` 着色 | 全局 program manifold | 当前是“彩色噪声图” |
| Figure 3B | 与 3A 同坐标 | 同上 | 按 `category` 着色 | program 在大类上具有结构组织 | 比 3A 有用得多 |
| Figure 3D | `category == endothelial` | `cosine` | EC programs on-data label | EC programs 有层级结构 | 作为补图/补证据有价值 |
| Figure 4A | `tissue == gut` | `cosine` | gut programs 的 program/category UMAP | gut reference 内部结构有组织性 | category 版比 program_id 版更有信息 |
| Figure 4X | 未实现 | 未实现 | “3 new programs” 对参考程序的相似性 | 支持新程序与参考 dictionary 的对齐 | 目前只是占位符 |

## 4. Quantitative State of the Current Analysis

结合 notebook 输出和原始文件内容，这套分析目前的实际覆盖范围如下：

- `1975` 个 `network` 文件
- 过滤后保留 `90701` 个模块
- 其中只有 `66960` 个模块被映射到了 `1534` 个 `program`
- 也就是说，有 `23741` 个过滤后模块没有进入后续任何 program-based UMAP
- 在已分配 program 的模块中，又有一部分 `category` 实际是 `NA`

几个关键量化事实需要明确写进合作讨论里：

### 4.1 Roughly one quarter of retained modules are excluded

这是目前最大的解释风险之一。

- 保留模块总数：`90701`
- 有 program assignment 的模块：`66960`
- 无 program assignment 的模块：`23741`

也就是说，后面所有按照 `program_id`、`category`、`gut`、`endothelial` 的图，本质上都只在已分配的那部分模块上作图。

这并不意味着做法错误，但意味着：

- 这些图展示的是“已进入 dictionary 的那部分结构”
- 不是“全部保留模块的完整结构”

如果不把这一点说清楚，图面会显得比真实情况更干净、更确定。

### 4.2 The top 100 programs dominate the assigned module space

Top 100 programs 对应的模块数约为：

- `40422`

这意味着：

- Top 100 programs 已经覆盖了约 `60%` 的已分配模块

因此 Figure 1D / 1E 的“top100 manifold”虽然看上去像一个代表性子集，但它其实是高度头部化的子空间，更多反映的是高频 shared / immune / common programs 的结构，而不是长尾 program 的稳定性。

这会带来两个后果：

- Figure 1E 的“不同 collection 混合得很好”在某种程度上是预期结果，因为这些头部 program 本来就跨研究反复出现
- 如果要把它作为“无批次偏差”的证据，强度是不够的

### 4.3 The endothelial and gut subsets are biologically meaningful in size

两个子集尤其值得保留：

- endothelial subset：`3023` 个模块，`90` 个 EC programs
- gut subset：`2993` 个模块，`353` 个 gut-related programs

这点很重要，因为它们不是几个零散点，而是足以支持局部结构分析的真实子空间。

其中：

- `90` 个 EC programs 正好与 [`Fig_3.md`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/docs/designs/Fig_3.md) 的设计目标对齐
- gut subset 可以作为 [`Fig_4.md`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/docs/designs/Fig_4.md) 的“reference reliability”补充证据

## 5. Scientific Value of This Notebook

这本 notebook 真正有价值的部分，不是“画了几个 UMAP”，而是它提出了四个可以写进论文叙事的支撑点。

### 5.1 It tests recurrence at the module level, not only at the final program level

GPD 的最终资源单位是 `program`，但 dictionary 的可靠性并不只取决于最终程序名是否合理，更取决于：

- 来自不同 network 的模块
- 是否会在 gene composition 空间里重复聚到一起

这本 notebook 恰好在做这件事。

这比直接展示“program x program 相似度热图”多了一层证据：

- 热图告诉读者 program 彼此相似
- module manifold 告诉读者同一个 program 是由大量重复观察支撑起来的

这是值得保留的。

### 5.2 It gives a visual handle on cross-study mixing

Figure 1E 的思路本身是对的：

- 如果同一个 program 的模块来自多个 collection
- 并且这些模块在局部邻域中可以混在一起

那么至少说明这个 program 不是单一研究或单一 collection 驱动的伪聚类。

问题不在于这个方向错，而在于现在只停留在“看起来混得不错”。

### 5.3 It shows that broad biological categories are structurally organized

Figure 3B 是这套 notebook 里最有潜力的一张图之一。

它传达的信息是：

- 全部 1534 个 program 并不是随机散落
- broader categories 在模块空间中确实呈现出结构组织
- `Shared` 像骨架一样广泛铺开
- 某些 cell-type-focused 类别形成较明显子团

这个信息对“dictionary 具有层级结构”是有帮助的。

### 5.4 It creates a path for projecting new programs into the reference space

最后那个 `Figure 4X to be done` 虽然没实现，但思路很重要：

- 如果能把新程序投影到参考模块空间
- 再显示其对最近邻参考 programs 的相似性

那就能把“新数据 -> 参考 dictionary”的关系变得可视且可解释。

这对 Figure 4 的 narrative 很有帮助。

## 6. Why It Is Not Yet Ready for a Main Figure

### 6.1 The similarity definition is not clean enough

当前 notebook 在不同子集中混用了两套距离：

- 全局 / top100：`jaccard`
- endothelial / gut：`cosine`

这里最大的问题不是“哪个更好”，而是：

- 为什么 top100 和全局用 Jaccard
- 为什么局部子集改成 Cosine
- 两种度量下得到的结构是否稳定

notebook 没有给出解释。

另外，`X` 存的是 `Degree` 权重，而不是显式二值 gene set。

这会导致一个定义层面的不透明：

- 如果目标是 gene overlap，应该明确说明是否先二值化
- 如果目标是 weighted profile similarity，那 Jaccard 就不是最自然的表述

更关键的是：

- `layers["rank"]` 已经构建了
- `keep_top_rank` 参数也已经写在函数里
- 但两者在后续分析中完全没有被用到

这说明当前 notebook 仍停留在“先把图跑出来”的阶段，尚未把相似度口径定死。

### 6.2 Metadata hygiene is not ready for publication

`category` 字段目前明显存在清洗问题：

- `Shared` 和 `shared` 同时存在
- `TBD` 仍被保留
- `NA` 在 pandas 中会直接变成缺失

这会直接影响 Figure 3B 和 Figure 4A 的可信度，因为：

- 图里出现的灰色或缺失点，有一部分并不是“真正未知”
- 而是元数据清洗尚未完成

此外，`tissue` 和 `program_tissue_origin` 的命名体系也不完全一致：

- 一个字段里是 `bone_marrow`
- 另一个字符串里可能写成 `bone marrow`

这类命名不统一在做 annotation、legend、summary table 时会持续制造麻烦。

### 6.3 Several plots are visually honest but publication-wise too weak

当前图面最大的问题不是“丑”，而是“信息和编码不匹配”。

典型例子有三个。

#### Figure 3A problem

按 `program_id` 给 `1534` 个 program 上色，本质上就是 confetti plot。

它可以证明“图确实画出来了”，但不能帮助读者读出任何结构。

#### Figure 1E problem

按 `collection` 上色的混色图有直觉价值，但：

- 颜色类别太多
- 没有 legend
- 也没有 quantitative score

最终只能停留在“肉眼感觉混得不错”。

#### Figure 4A program-id version problem

gut subset 的 `program_id` on-data label 版在中心区域已经明显拥挤。

真正有信息的其实是 `category` 版，而不是给 300 多个 program 全部贴标签。

### 6.4 The current notebook can overstate cleanliness by excluding hard cases

如果后续图只保留：

- 已分配 program 的模块
- 且主要展示高频 top programs

那么最终视觉效果一定会比“完整保留模块空间”更干净。

这不是造假，但如果不把 excluded fraction 写清楚，会导致图面偏乐观。

### 6.5 The strongest claim currently lacks quantitative support

Figure 1E 想证明的是：

- 同一 program 在不同 collection 中重复出现
- 这些来源并没有主导 UMAP 结构

这是很强的 claim。

但当前只用了一个可视化。

如果要把这个 claim 写进主文，至少应补一个或多个量化指标：

- program 内部的 collection entropy
- neighborhood mixing score
- kNN purity / inverse purity
- silhouette by program vs silhouette by collection
- LISI / kBET 类似的 mixing 指标

否则这张图更适合作为启发式图，不适合作为主证据。

## 7. Relationship to Existing Figure Design Docs

这本 notebook 与现有 figure 设计的关系，不是替代，而是补强。

### 7.1 Relative to Figure 1

[`Fig_1.md`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/docs/designs/Fig_1.md) 当前要求的是：

- workflow 要清楚
- coverage 要可比
- top100 相似度结构要一眼可读

因此 notebook 里的 top100 UMAP：

- 可以作为补图或协作讨论图
- 但不应替代 Figure 1 设计里主推的相似度热图

原因很简单：

- 热图更适合展示块状结构和排序规则
- UMAP 更适合补充“模块层 recurrence”和“cross-study mixing”

### 7.2 Relative to Figure 3

[`Fig_3.md`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/docs/designs/Fig_3.md) 强调的是 EC program 的层级结构。

notebook 的 endothelial UMAP 恰好抓住了一个很好的补充点：

- 90 个 EC programs 对应的大量模块在局部空间内确实有组织性

这非常适合作为：

- Figure 3 supplement
- 或者主图 caption / results 中的 supporting sentence

但它仍不能替代 Figure 3 主设计中的：

- 明确排序的 EC similarity heatmap
- 以及 general / tissue-specific / tumor 的结构分层

### 7.3 Relative to Figure 4

[`Fig_4.md`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/docs/designs/Fig_4.md) 当前最需要的是：

- `program -> domain` 的空间注释链条
- 而不是另一个 reference-only UMAP

因此 gut program manifold 的最好位置是：

- 作为补图
- 或作为 Figure 4 开头一段 supporting validation

它可以帮助说明：

- gut reference 本身在 module space 中有结构

但它不能替代：

- CRC 空间域注释流程图
- domain map
- domain x program matrix

## 8. Concrete Improvements Worth Making

下面按优先级列出我认为值得立刻推进的改进。

### 8.1 First clean the metadata, then draw anything

建议先做元数据统一化：

- 合并 `Shared` / `shared`
- 明确定义 `NA`、`TBD` 是否保留为单独 category
- 统一 `tissue` 命名风格
- 把 `program_tissue_origin` 从字符串解析成结构化字段

最少应得到：

- `clean_category`
- `dominant_tissue`
- `dominant_tissue_fraction`
- `tissue_entropy`

这样后续所有 label、legend、summary 才会稳定。

### 8.2 Freeze one explicit similarity definition

建议不要再“不同 panel 换一个 metric”，而应明确写出至少一版主分析口径。

更稳妥的做法是做三套比较，然后选一套固定：

1. 二值基因集合上的 Jaccard
2. `Degree` 权重上的 Cosine
3. 截断到 top-ranked genes 后的 overlap / rank-based similarity

重点不是一定选哪一个，而是：

- 要让合作者和审稿人知道这个 manifold 的几何意义到底是什么

### 8.3 Add quantitative reliability metrics

如果这套图要承担“程序可靠性”叙事，就必须补量化。

最低建议包括：

- within-program neighborhood purity
- between-program separation
- collection mixing score
- tissue mixing score
- bootstrap stability 或 subsampling stability

最实用的图形可以是：

- 一个全局 summary panel
- 加一个 top programs / EC / gut 的局部示例

### 8.4 Replace the unreadable panels with structure-first panels

我建议对现有图面做如下取舍：

- 保留 `Figure 3B` 的方向
- 弱化或删除 `Figure 3A` 这种 1534 program confetti plot
- `Figure 1E` 从单纯颜色混图升级为“混图 + mixing quantification”
- `Figure 4A` 优先保留 category 版，不保留 full on-data `program_id` 版

### 8.5 Make the “new program projection” panel real

当前最有潜力但尚未完成的是 `Figure 4X`。

建议把它做成一个真正可解释的 panel：

- 输入 3 个 new programs
- 计算其对 reference programs 的相似度
- 标出 top-k nearest reference programs
- 同时显示它们在 reference manifold 上的投影位置

最佳图形语法不是再贴一堆标签，而是：

- 左侧：reference manifold with highlighted anchors
- 右侧：每个 new program 对 top reference neighbors 的 similarity barplot

## 9. Recommended Figure Grammar for a Collaboration Version

如果目标是做一张“合作讨论版结构验证图”，我建议这样组织，而不是直接沿用 notebook 原图。

### Panel CO-A. Global module manifold by broad category

- 全部已分配 modules
- 按清洗后的 broad category 着色
- 只标注少数关键类别
- 图注写明 excluded unassigned modules 数量

它负责回答：

- dictionary 是否有全局结构骨架

### Panel CO-B. Cross-study mixing quantification

- 保留一个简化版 top100 manifold
- 旁边增加 collection mixing quantification

它负责回答：

- 同一 program 是否由多研究重复支持

### Panel CO-C. Endothelial submanifold

- 只展示 EC subset
- 用 class hull / density / selected labels
- 不要给 90 个 program 全部贴字

它负责回答：

- EC programs 的局部层级是否存在

### Panel CO-D. Gut submanifold

- 保留 gut subset
- 主图用 category
- 辅助显示 selected representative programs

它负责回答：

- gut reference 内部是否存在清晰可解释的局部组织

### Panel CO-E. New-program projection

- 显示 3 个新程序如何落到 reference structure 上
- 同时用 barplot 给出最近邻 reference similarity

它负责回答：

- 新数据不是黑箱匹配，而是可以放回现有 dictionary 空间解释

## 10. Executable Pipeline

这部分已经从“建议”收敛为可执行脚本，统一放在 [`src/Add_26/Fig_Co_1`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/src/Add_26/Fig_Co_1)。

当前实现不是简单照搬 notebook，而是做了四个关键收敛：

- 固定了输入来源、过滤规则、随机种子和输出目录
- 把 notebook 中分散的 metadata attach / UMAP / panel 绘图拆成可复用脚本
- 增加了 module-level mixing / purity 的定量指标，而不只停留在视觉印象
- 把“3 new programs 投影到参考空间”做成了真正可运行的独立脚本

### 10.1 Implemented scripts

- [`fco1_common.py`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/src/Add_26/Fig_Co_1/fco1_common.py)
  - 公共路径、颜色、分类清洗、标签绘图、缓存目录设置
- [`FCO1_01_build_module_space.py`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/src/Add_26/Fig_Co_1/FCO1_01_build_module_space.py)
  - 从 `networks/*.modules.txt` 构建 module-by-gene 稀疏矩阵
  - 附加 `program/category/tissue/dataset/collection/sample` 元数据
  - 输出 `h5ad`、obs 表、program summary、build manifest
- [`FCO1_02_compute_structure_metrics.py`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/src/Add_26/Fig_Co_1/FCO1_02_compute_structure_metrics.py)
  - 对已分配 modules 做 SVD latent embedding
  - 生成 global / top100 / endothelial / gut 四类 UMAP 坐标
  - 计算 `same_program_neighbor_fraction`
  - 计算 `collection_neighbor_entropy_norm`
  - 计算 `tissue_neighbor_entropy_norm`
  - 汇总 program-level metrics 和 subset summary
- [`FCO1_03_plot_structure_panels.py`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/src/Add_26/Fig_Co_1/FCO1_03_plot_structure_panels.py)
  - 输出合作版结构图 panels 与 summary grid
- [`FCO1_04_project_query_programs.py`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/src/Add_26/Fig_Co_1/FCO1_04_project_query_programs.py)
  - 将外部 query program 投影到参考 latent / UMAP 空间
  - 支持用户自定义 `query.tsv`
  - 也支持从参考 program 自动生成 demo query
- [`FCO1_run_pipeline.sh`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/src/Add_26/Fig_Co_1/FCO1_run_pipeline.sh)
  - 一键串联执行 01/02/03/04

### 10.2 Fixed output layout

数据和图都固定落在 Add_26 目录体系下，避免 notebook 式散落输出：

- 结果表：`results/Add_26/Fig_Co_1/`
- 图文件：`figures/Add_26/Fig_Co_1/`
- 构建报告：`reports/Add_26/Fig_Co_1/`

当前已经实测生成的结果文件包括：

- [`fco1_module_space.h5ad`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/results/Add_26/Fig_Co_1/fco1_module_space.h5ad)
- [`fco1_module_space_obs.tsv`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/results/Add_26/Fig_Co_1/fco1_module_space_obs.tsv)
- [`fco1_program_summary.tsv`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/results/Add_26/Fig_Co_1/fco1_program_summary.tsv)
- [`fco1_program_metrics.tsv`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/results/Add_26/Fig_Co_1/fco1_program_metrics.tsv)
- [`fco1_subset_summary.tsv`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/results/Add_26/Fig_Co_1/fco1_subset_summary.tsv)
- [`fco1_global_assigned_umap.tsv`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/results/Add_26/Fig_Co_1/fco1_global_assigned_umap.tsv)
- [`fco1_top100_umap.tsv`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/results/Add_26/Fig_Co_1/fco1_top100_umap.tsv)
- [`fco1_endothelial_umap.tsv`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/results/Add_26/Fig_Co_1/fco1_endothelial_umap.tsv)
- [`fco1_gut_umap.tsv`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/results/Add_26/Fig_Co_1/fco1_gut_umap.tsv)
- [`fco1_projection_top_neighbors.tsv`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/results/Add_26/Fig_Co_1/fco1_projection_top_neighbors.tsv)
- [`fco1_projection_query_summary.tsv`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/results/Add_26/Fig_Co_1/fco1_projection_query_summary.tsv)

### 10.3 Implemented figure set

当前合作版已经输出以下图：

- [`FigCO1A_global_broad_category_umap.png`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/figures/Add_26/Fig_Co_1/FigCO1A_global_broad_category_umap.png)
- [`FigCO1B_top100_program_manifold.png`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/figures/Add_26/Fig_Co_1/FigCO1B_top100_program_manifold.png)
- [`FigCO1C_top100_collection_mixing.png`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/figures/Add_26/Fig_Co_1/FigCO1C_top100_collection_mixing.png)
- [`FigCO1D_endothelial_submanifold.png`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/figures/Add_26/Fig_Co_1/FigCO1D_endothelial_submanifold.png)
- [`FigCO1E_gut_submanifold.png`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/figures/Add_26/Fig_Co_1/FigCO1E_gut_submanifold.png)
- [`FigCO1F_subset_metrics_summary.png`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/figures/Add_26/Fig_Co_1/FigCO1F_subset_metrics_summary.png)
- [`FigCO1_summary_grid.png`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/figures/Add_26/Fig_Co_1/FigCO1_summary_grid.png)
- [`FigCO1_projection_demo_M0019.png`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/figures/Add_26/Fig_Co_1/FigCO1_projection_demo_M0019.png)
- [`FigCO1_projection_demo_M0051.png`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/figures/Add_26/Fig_Co_1/FigCO1_projection_demo_M0051.png)
- [`FigCO1_projection_demo_M0065.png`](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/figures/Add_26/Fig_Co_1/FigCO1_projection_demo_M0065.png)

每张图同时输出 `png` 和 `pdf`。

### 10.4 Recommended execution commands

单步执行：

```bash
conda run --no-capture-output -n gpd_web python src/Add_26/Fig_Co_1/FCO1_01_build_module_space.py
conda run --no-capture-output -n gpd_web python src/Add_26/Fig_Co_1/FCO1_02_compute_structure_metrics.py
conda run --no-capture-output -n gpd_web python src/Add_26/Fig_Co_1/FCO1_03_plot_structure_panels.py
conda run --no-capture-output -n gpd_web python src/Add_26/Fig_Co_1/FCO1_04_project_query_programs.py --demo-query-programs M0019,M0051,M0065
```

一键运行：

```bash
conda run --no-capture-output -n gpd_web bash src/Add_26/Fig_Co_1/FCO1_run_pipeline.sh
conda run --no-capture-output -n gpd_web bash src/Add_26/Fig_Co_1/FCO1_run_pipeline.sh --steps 01,02,03,04 --demo-query-programs M0019,M0051,M0065
```

### 10.5 Engineering optimizations relative to the notebook

相对于原 notebook，这套脚本版做了几项实质性优化：

- 不再依赖 notebook cell 执行顺序，输入输出完全显式
- 不再用 Scanpy 默认色表直接硬画高类别数 panel，而是按 broad category / highlighted programs 分层绘图
- 对 `categorical` 元数据做了更稳的字符串化处理，避免 `pandas categorical fillna` 运行时错误
- 在 `gpd_web` 环境里显式处理 `matplotlib/numba` 缓存目录，解决 `umap` 导入缓存报错
- 用 program-level 和 subset-level summary 表支撑图，而不是只留下最终 png

## 11. gpd_web Test Status

以下命令已经在 `gpd_web` 环境下实际执行通过：

- `FCO1_01_build_module_space.py`
- `FCO1_02_compute_structure_metrics.py`
- `FCO1_03_plot_structure_panels.py`
- `FCO1_04_project_query_programs.py --demo-query-programs M0019,M0051,M0065`
- `FCO1_run_pipeline.sh --steps 01,02,03`
- `FCO1_run_pipeline.sh --steps 03,04 --demo-query-programs M0019,M0051,M0065`

因此可以确认：

- 脚本不是“理论可运行”，而是已经在本仓库数据和 `gpd_web` 依赖环境中跑通
- 产物路径符合 Add_26 / Fig_Co_1 的目录约束
- 参考空间、结构指标、panel 出图和 query 投影四条主链均可执行

## 12. Final Judgment

我的最终判断现在可以更新为：

- 这套 notebook 思路已经被成功收敛为一条可复用的 figure pipeline，而不是一次性的 exploratory notebook
- 它最值得保留的四个核心价值没有变：`module-level recurrence`、`cross-study mixing`、`subset submanifold`、`new-program projection`
- 它现在已经具备 supplement-grade figure production 的工程基础

但如果目标是直接进入主文主图，仍然还有两类工作值得继续推进：

- 方法学层面：继续明确为什么全局选用当前 latent + UMAP 方案，以及是否需要补充更正式的 stability benchmark
- 图面层面：对最终保留的 3 到 5 个 panel 进一步精修图注、标签密度和 narrative 顺序

所以当前最合理的定位是：

- 它已经从“合作讨论草案”升级为“可执行的合作版结构验证管线”
- 下一步不是再回 notebook 调小修小补，而是围绕这些脚本继续收敛成最终投稿版 panel 组合
