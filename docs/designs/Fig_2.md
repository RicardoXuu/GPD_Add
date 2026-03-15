# Figure 2 Design Spec

## 1. Figure mission

Figure 2 的使命是把 `pDC` 与其他稀有细胞相关 program 的价值讲清楚：

1. 稀有程序不是噪声，而是跨数据集可复现的信号。
2. hub genes 的可解释性强于单基因 marker。
3. program 的组织来源与网络来源具有明确结构。

## 2. Deep Chat synthesis used here

本图从 Deep Chat 中吸收的关键判断：

- 现有 `circos` 在主图中过多，严重伤害可读性。
- UMAP 之间若色标不统一，会误导跨数据集比较。
- 稀有细胞相关 panel 必须让审稿人快速看到“少但稳定”的证据。
- 组织来源展示应服务于免疫叙事，而不是颜色展示。

## 3. Existing code baseline

- `src/Fig_2/Fig2A_M19_pDCs_Network.R`
- `src/Fig_2/Fig2A_M19_pDCs_expression.R`
- `src/Fig_2/Fig2A_M19_pDCs_expression.py`
- `src/Fig_2/Fig2A_M19_pDCs_modules.R`
- `src/Fig_2/Fig2B_M39_M21_M87_Network.R`
- `src/Fig_2/Fig2C_M19_M39_M21_M87_tissue.origins.R`
- `src/Fig_2/Fig2D_Other_Programs_Network.R`
- `src/demo/gp_circos.R`

判断：

- 现有数据组织方式可复用。
- 主图图形类型需要重判，不能只微调 circos。

## 4. Chosen figure structure

### Panel A

- 主题：Program M19 的网络拓扑与跨数据集表达
- 形式：左侧 hub-centered topology 图，右侧多数据集 UMAP 小面板
- 强制统一：
  - UMAP 表达色标
  - pDC 高亮逻辑
  - 数据集面板格式

### Panel B

- 主题：M19 hub genes 的可解释性
- 形式：Top hub genes horizontal lollipop 或条形图
- `circos` 不再作为主图首选

### Panel C

- 主题：DC-related programs 的组织来源
- 形式：program × organ 比例热图
- 若堆叠条保留，仅限补图

### Panel D

- 主题：其他稀有细胞 program 的 hub gene 概览
- 形式：small multiples hub gene barplots
- 最多保留一个 circos 作为补图示例

## 5. Panel-level redesign targets

### 5.1 Panel A network plus UMAP

- 当前问题：
  - 网络标签拥挤
  - pDC 高亮颜色与表达色图混淆
  - 数据集之间不可直接比较
- 最终目标：
  - 左侧拓扑图能看出核心 hub gene
  - 右侧三组 UMAP 能一眼看出跨数据集复现
- 设计判断：
  - 网络图只标注 8 到 12 个核心基因
  - 节点大小表示频次或度
  - marker gene 用单独强调色
  - 每个数据集旁必须写细胞数与 pDC 占比

### 5.2 Panel B M19 hubs

- 当前问题：
  - circos 不适合支持“哪些 hub 最重要”这个问题
- 最终目标：
  - 审稿人可快速识别 marker-rich hubs
- 设计判断：
  - 主图转为水平条形或棒棒糖图
  - marker 基因用红色文本或边框

### 5.3 Panel C tissue origins

- 当前问题：
  - 类别过多导致 legend 爆炸
- 最终目标：
  - 看出 M19/M39/M21/M87 的主要来源组织
- 设计判断：
  - 只保留 Top organ
  - 其余合并 Others
  - 排序贴合免疫系统叙事

### 5.4 Panel D rare programs

- 当前问题：
  - 继续使用 circos 只会重复 Panel B 的阅读问题
- 最终目标：
  - 将多个稀有程序做成易于平行比较的小面板
- 设计判断：
  - 每个程序只展示 Top 10 hubs
  - 保持统一 y 轴或清楚写明是否自由尺度

## 6. Code landing plan

建议新代码落在 `src/Add_26/Fig_2/`：

- `F2_01_prepare_program_hubs.R`
  - 统一整理 M19 和其他 rare programs 的 hub gene 频次表
- `F2_02_m19_network_topology.R`
  - 用 `igraph` 或 `ggraph` 输出可读 topology 图
- `F2_03_m19_umap_panels.py`
  - 负责提取和导出统一色标的表达图层数据
- `F2_04_dc_origin_heatmap.R`
  - 输出组织来源热图
- `F2_05_rare_program_small_multiples.R`
  - 输出多个稀有 program 的 hub gene 小面板

判断：

- UMAP 数据提取保留 Python 可接受，但最终版式最好在 R 或矢量排版中统一。

## 7. Expected source tables

- `results/Fig_2/fig2a_m19_network_nodes.tsv`
- `results/Fig_2/fig2a_m19_network_edges.tsv`
- `results/Fig_2/fig2a_m19_umap_metadata.tsv`
- `results/Fig_2/fig2b_m19_hub_gene_counts.tsv`
- `results/Fig_2/fig2c_dc_program_organ_fraction.tsv`
- `results/Fig_2/fig2d_rare_program_hub_gene_counts.tsv`

## 8. Expected figure outputs

- `figures/Fig_2/Fig2A_m19_network_umap.pdf`
- `figures/Fig_2/Fig2B_m19_hubs.pdf`
- `figures/Fig_2/Fig2C_dc_origins.pdf`
- `figures/Fig_2/Fig2D_rare_programs.pdf`

## 9. Visual grammar

- pDC 高亮色必须与表达热度图分离
- UMAP 背景细胞统一浅灰
- hub gene 条形图使用同一排序逻辑
- marker 基因强调方式与 Fig 3 保持一致

## 10. Validation checklist

- 三个数据集的 UMAP 色标是否一致
- 网络图是否仍然文字拥挤
- 组织来源是否无需大 legend 也能读懂
- rare cell programs 是否能平行比较
- 主图是否仅保留必要信息，circos 是否下沉到补图

## 11. Priority and difficulty

- 优先级：`High`
- 设计难度：`Low-Medium`
- 建议工期：`3 to 4 days`
