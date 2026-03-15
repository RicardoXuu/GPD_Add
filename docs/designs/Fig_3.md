# Figure 3 Design Spec

## 1. Figure mission

Figure 3 需要讲清楚内皮细胞 program 的层级结构与应用价值：

1. 存在跨组织共享的 general EC programs。
2. 也存在组织特异和肿瘤相关 EC programs。
3. 这些 program 的 hub genes 和疾病来源具有明确解释性。

## 2. Deep Chat synthesis used here

固定采用的判断：

- 大矩阵必须说明排序规则，否则块状结构不可信。
- 多个 circos 会把证据链变成装饰。
- 疾病来源是组成问题，不应使用十几种颜色硬堆。
- 图 3 的关键是层级关系清楚，而不是展示尽可能多的 gene label。

## 3. Existing code baseline

- `src/Fig_3/Fig3A_Endothelial_all_type.R`
- `src/Fig_3/Fig3B_Endothelial_network_1_General .R`
- `src/Fig_3/Fig3C_Endothelial_network_2_Specific.R`
- `src/Fig_3/Fig3D_Endothelial_disease.R`
- `src/Fig_3/Fig3E_Endothelial_network_3_TEC.R`

判断：

- EC program 整理逻辑基本可沿用。
- 图形表达需要显著简化和重组。

## 4. Chosen figure structure

### Panel A

- 主题：90 个 EC programs 的相似度结构
- 形式：主热图
- 必须显示：
  - 排序规则
  - general / tissue-specific / tumor 三类注释
  - 明显的块状边界

### Panel B

- 主题：general EC programs 的 hub genes
- 形式：Top hub genes 条形图

### Panel C

- 主题：tissue-specific EC programs 的 hub genes
- 形式：同上，使用统一模板

### Panel D

- 主题：EC program 的疾病来源
- 形式：系统级归并组成图

### Panel E

- 主题：tumor EC programs 的 hub genes
- 形式：同 B/C

## 5. Panel-level redesign targets

### 5.1 Panel A similarity map

- 当前问题：
  - 块状结构存在，但排序逻辑和对比度不足
- 最终目标：
  - 读者能区分共享 EC、组织特异 EC、肿瘤 EC
- 设计判断：
  - 使用 `ComplexHeatmap`
  - 可加入简化 dendrogram
  - 顶部 annotation bar 标出三大类

### 5.2 Panels B C E hub genes

- 当前问题：
  - 多个 circos 造成冗余和阅读负担
- 最终目标：
  - 每类 program 的核心 hub 与 marker 一眼可见
- 设计判断：
  - 三个 panel 使用完全一致的横向条形模板
  - 每个 program 只保留 Top 10 hub genes
  - 允许在右侧加 2 到 3 个 marker 注释

### 5.3 Panel D disease origins

- 当前问题：
  - 疾病颜色类别过多，无法形成主结论
- 最终目标：
  - 看出 tumor EC 是否偏向 cancer 类，其他 EC 是否更多来自 normal 或炎症系统
- 设计判断：
  - 归并为 `Normal / Cancer / Immune-Inflammatory / Cardiovascular / Neurologic / Respiratory / Other`
  - 主图可进一步压缩为 `Normal / Cancer / Other`

## 6. Code landing plan

建议新代码落在 `src/Add_26/Fig_3/`：

- `F3_01_prepare_ec_program_tables.R`
  - 汇总 EC programs、相似度矩阵、hub gene 表和疾病来源表
- `F3_02_ec_similarity_heatmap.R`
  - 负责 Panel A
- `F3_03_ec_hub_barplots.R`
  - 同时输出 B、C、E 的统一小面板
- `F3_04_ec_disease_composition.R`
  - 负责疾病归并和 Panel D

## 7. Expected source tables

- `results/Fig_3/fig3a_ec_similarity_matrix.tsv`
- `results/Fig_3/fig3a_ec_program_annotation.tsv`
- `results/Fig_3/fig3bce_ec_hub_gene_counts.tsv`
- `results/Fig_3/fig3d_ec_disease_group_fraction.tsv`

## 8. Expected figure outputs

- `figures/Fig_3/Fig3A_ec_similarity.pdf`
- `figures/Fig_3/Fig3B_general_ec_hubs.pdf`
- `figures/Fig_3/Fig3C_specific_ec_hubs.pdf`
- `figures/Fig_3/Fig3D_ec_disease_origin.pdf`
- `figures/Fig_3/Fig3E_tumor_ec_hubs.pdf`

## 9. Visual grammar

- B/C/E 使用相同条形图模板
- marker 强调色与 Fig 2 统一
- Disease composition 使用系统级有限颜色集
- A 的 annotation bar 应与全文 program 分类颜色保持一致

## 10. Validation checklist

- 排序规则是否在 Panel A 中显式说明
- 三类 EC 是否可直接辨认
- B/C/E 是否还保留了不必要的 circos 复杂度
- Disease 来源是否不再依赖巨大 legend
- 是否形成 `general -> specific -> disease/tumor` 的叙事闭环

## 11. Priority and difficulty

- 优先级：`High`
- 设计难度：`Medium`
- 建议工期：`3 to 5 days`
