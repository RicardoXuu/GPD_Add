# Figure 5 Design Spec

## 1. Figure mission

Figure 5 必须把 GPD 从“可注释资源”提升到“可解释疾病遗传信号的 program map”。

它要证明：

1. GWAS trait 信号会收敛到特定 program。
2. 这些 program 能进一步收敛到可解释的细胞类型层面。
3. 读者能看出跨 trait 的共享结构，而不是只看到一堆显著性点。

## 2. Deep Chat synthesis used here

本图是 Deep Chat 中最明确、最强约束的一张图。固定采用的判断如下：

- 当前问题不是“难看”，而是“无法形成主结论”。
- 所有 bubble panel 必须共享统一视觉语法。
- 5D 是当前最危险的 panel，必须结构性重做。
- 5G 类型的 summary panel 是必要的，不是可有可无的装饰。
- 程序标签应显示 `编号 + 注释名`，避免纯编号失去解释性。
- 统计结果需要完整 trace table，可回溯到 overlap、OR、p、q、ER 等字段。

## 3. Existing code baseline

- `src/Fig_5/Fig5B_Blood_GWAS_bubble_plot.R`
- `src/Fig_5/Fig5C_ Brain_GWAS_bubble_plot.R`
- `src/Fig_5/Fig5D_ Brain_deep_GWAS_bubble_plot.R`
- `src/Fig_5/Fig5E_ gut_deep_GWAS_bubble_plot.R`
- `src/Fig_5/Fig5F_ kidney_deep_GWAS_bubble_plot.R`

判断：

- 当前代码按 panel 分散，但图形语法没有收敛。
- 需要先统一 enrichment 长表，再分发到不同 panel。

## 4. Chosen figure structure

### Panel A

- 主题：GWAS enrichment workflow
- 形式：参数显式的流程图
- 必须包含：
  - variant to gene mapping
  - program gene set 定义
  - enrichment test
  - background gene universe
  - BH-FDR
  - output split to `program-trait pairs` and `trait to cell type map`

### Panels B C E F

- 主题：不同系统中的 trait-program enrichment
- 形式：统一语法 bubble panel
- 规则：
  - 只保留 Top programs
  - x 轴按 cell type 分组
  - 色标统一为 `-log10(FDR)`
  - 点大小统一为 `ER`

### Panel D

- 主题：Brain / psychiatric traits 的共享收敛结构
- 主方案：聚类热图
- 备选方案：trait-program 二部网络
- 当前默认决策：主文采用聚类热图，网络图作为补图或探索图

### Panel G

- 主题：细胞类型层面的 trait coverage summary
- 形式：条形图或 Cleveland dot plot
- 用于把整张图从结果清单提升为“遗传收敛地图”

## 5. Panel-level redesign targets

### 5.1 Panel A workflow

- 当前问题：
  - 缺乏统计口径与背景集信息
- 最终目标：
  - 读者能直接知道 enrichment 是如何计算的
- 设计判断：
  - Panel A 是 Methods 和 Results 之间的桥，不是装饰流程箭头

### 5.2 Panels B C E F unified bubble panels

- 当前问题：
  - 不同 panel 的排序、色标和点大小可比性不足
  - E 只有一行时信息量太低
- 最终目标：
  - 形成可横向比较的系统级 enrichment 视图
- 设计判断：
  - 色标固定 `0 to 10`, `>=10 saturates`
  - ER 大小固定示例点 `1 / 5 / 10`
  - E 如果仍然只剩 CRC 单一 trait，则改为横向条形图或并入 digestive panel

### 5.3 Panel D brain traits

- 当前问题：
  - trait 多、program 多、标签密，完全不可读
- 最终目标：
  - 显示 shared programs、trait clusters 和 cell-type convergence
- 当前确定方案：
  - 主文用热图
  - 只保留至少被 2 个 trait 命中的 program，或每个 trait Top 10 的并集
  - 行侧注释为 trait category
  - 列侧注释为 program cell type
- 备选方案：
  - 二部网络图只作为补充，不作为当前主文默认方案

### 5.4 Panel G summary

- 当前问题：
  - 原图没有一句话总结“哪些细胞类型最重要”
- 最终目标：
  - 让审稿人能一句话读出结论层级
- 设计判断：
  - 以 cell type 为聚合单位，统计显著 trait 数量或 trait category 数量

## 6. Code landing plan

建议新代码落在 `src/Add_26/Fig_5/`：

- `F5_01_prepare_enrichment_tables.R`
  - 合并并标准化所有 GWAS enrichment 结果
  - 输出统一长表和 program metadata
- `F5_02_workflow_diagram.R`
  - 负责 Panel A
- `F5_03_system_bubble_panels.R`
  - 负责 B、C、E、F
- `F5_04_brain_trait_heatmap.R`
  - 负责 D 的主方案
- `F5_05_celltype_trait_summary.R`
  - 负责 G
- `F5_06_trait_program_bipartite.py`
  - 作为探索图或补图方案，不是首个主文交付

判断：

- 主文主线尽量全部在 R 中完成，便于统一图形风格。
- Python 只为网络图探索和可交互输出预留。

## 7. Expected source tables

- `results/Fig_5/fig5_enrichment_long.tsv`
- `results/Fig_5/fig5_program_metadata.tsv`
- `results/Fig_5/fig5_trait_metadata.tsv`
- `results/Fig_5/fig5_brain_heatmap_matrix.tsv`
- `results/Fig_5/fig5_celltype_summary.tsv`
- `results/Fig_5/fig5_stats_trace.tsv`

`fig5_stats_trace.tsv` 至少包含：

- `figure`
- `panel`
- `trait`
- `program`
- `cell_type`
- `n_prog_genes`
- `n_overlap`
- `odds_ratio`
- `effect_ratio`
- `p_value`
- `p_adj_method`
- `q_value`
- `ci_low`
- `ci_high`
- `background_gene_set`
- `seed`

## 8. Expected figure outputs

- `figures/Fig_5/Fig5A_gwas_workflow.pdf`
- `figures/Fig_5/Fig5BC_system_bubbles.pdf`
- `figures/Fig_5/Fig5D_brain_trait_heatmap.pdf`
- `figures/Fig_5/Fig5EF_system_bubbles.pdf`
- `figures/Fig_5/Fig5G_celltype_summary.pdf`
- `figures/Fig_5/Fig5D_brain_trait_network_optional.pdf`

## 9. Visual grammar

- 主色：Okabe-Ito 系列用于分类
- 连续色标：Viridis 或等价感知均匀色带
- 禁止红绿直接对撞
- Program 显示格式：`M047 Erythrocyte`
- Brain heatmap 的注释条必须与其他 bubble panel 的 cell type 配色一致

## 10. Validation checklist

- 所有 bubble panel 是否共享完全一致的色标和 size 映射
- Panel D 是否摆脱“密集点阵”问题
- Panel G 是否提供了全图结论总结
- trace table 是否足够回溯统计口径
- program 标签是否不再只显示纯编号

## 11. Priority and difficulty

- 优先级：`Critical`
- 设计难度：`High`
- 建议工期：`5 to 7 days`
