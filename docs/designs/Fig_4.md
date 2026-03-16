# Figure 4 Design Spec

## 1. Figure mission

Figure 4 是全文最关键的应用图之一，必须证明：

1. 参考 gene programs 可以有效注释 CRC Visium HD 空间数据。
2. `program -> domain` 的路径是可解释的，而不是黑箱分群。
3. tumor 与 TME 区域的空间结构可以被清楚讲述。

## 2. Deep Chat synthesis used here

本图从三轮 Deep Chat 得到的固定结论：

- `42 domains + rainbow legend` 是高风险表达方式，必须重构。
- `domain × program` 矩阵过宽、标签过密，是第二个高风险 panel。
- `program -> spatial domain` 的中间计算步骤必须出现在图里，而不能只在正文里暗示。
- 4D 到 4F 需要共享空间引导层、配色逻辑和标签体系。

## 3. Existing code baseline

当前主要旧脚本只有：

- `src/Fig_4/Fig4A_CRC_show.py`

判断：

- 现有脚本承担了过多任务，且硬编码了绝对路径。
- 必须拆分为多脚本，同时消除 mac 路径依赖。

## 4. Chosen figure structure

### Panel A

- 主题：CRC Visium HD 注释流程
- 形式：流程图
- 必须写出：
  - 16 um bins
  - de novo programs 数量
  - reference matching
  - spot × program matrix
  - KNN / Leiden
  - 最终 domain 输出

### Panel B

- 主题：空间域总览
- 形式：结构级 domain map
- 主图不直接展示 42 种颜色
- 主图展示 5 到 10 个高层结构域

### Panel C

- 主题：domain × program 关系
- 形式：精简后矩阵
- 只保留每个 domain 最具信息量的 Top programs
- 完整矩阵转补充表或补图

### Panels D to F

- 主题：Tumor domains 与两类 TME domains
- 形式：共享底图和轮廓的空间 zoom-in
- 颜色体系与注释体系必须完全一致

## 5. Panel-level redesign targets

### 5.1 Panel A workflow

- 当前问题：
  - 从 65 programs 到 42 domains 的中间步骤缺失
- 最终目标：
  - 审稿人可从图中直接理解计算链条
- 设计判断：
  - 流程图用规整方框和短标签
  - 不在图中堆过多 prose

### 5.2 Panel B domain overview

- 当前问题：
  - 42 色彩虹图不可读
- 最终目标：
  - 先让读者看懂结构层级，再去补图看完整 domain 编号
- 设计判断：
  - 主图采用结构级聚合
  - 补图保留完整 42 domain 映射

### 5.3 Panel C domain by program

- 当前问题：
  - 横轴 program 太多
  - 点大小和颜色双编码阅读成本高
- 最终目标：
  - 主图只展示“哪些 domain 对应哪些关键 program”
- 设计判断：
  - 优先拆成 `avg expression` 和 `fraction` 两种图层，或明确简化到 Top programs
  - `annotated vs novel` 用 annotation bar，而不是文字颜色

### 5.4 Panels D to F spatial interpretation

- 当前问题：
  - 缺乏空间引导和同一底图参照
- 最终目标：
  - 让 tumor core / edge / TME 区域关系一目了然
- 设计判断：
  - 统一轮廓、scale bar、配色家族
  - 每个放大 panel 直接写最强 program 或细胞类型解释

## 6. Code landing plan

建议新代码落在 `src/Add_26/Fig_4/`：

- `F4_01_crc_spatial_exports.py`
  - 从 AnnData 导出 domain、program score、坐标和 Figure 4 所需 meta 表
- `f4_common.py`
  - 负责 Figure 4 共用配色、program 元数据、空间底图和 scale bar helper
- `F4_02_crc_workflow_schematic.py`
  - 负责 Panel A，读取 workflow meta 表绘制整洁流程图
- `F4_03_crc_structural_domains.py`
  - 输出结构级 domain map 和完整 42 domain 补图
- `F4_04_crc_domain_program_matrix.py`
  - 输出精简版 Panel C 主图和 full-matrix 补图
- `F4_05_crc_tumor_tme_panels.py`
  - 输出 D、E、F 所需的统一底图和 zoom-in 图层
- `F4_run_pipeline.sh`
  - 服务器侧顺序运行 Figure 4 全部 Python 脚本，也可只重跑指定 step

判断：

- 本轮实现统一为 Python 脚本，避免同一主图在 R / Python 间频繁切换。
- 空间点位和 Scanpy 图层继续由 Python 负责更现实。
- 最终图层命名和输出路径必须统一，避免单脚本写满所有逻辑。

## 7. Expected source tables

- `data/Add_26/Fig_4/fig4_program_metadata.tsv`
- `results/Add_26/Fig_4/fig4a_crc_workflow_meta.tsv`
- `results/Add_26/Fig_4/fig4b_domain_mapping_full.tsv`
- `results/Add_26/Fig_4/fig4b_domain_mapping_structural.tsv`
- `results/Add_26/Fig_4/fig4c_domain_program_top_table.tsv`
- `results/Add_26/Fig_4/fig4c_domain_program_full_matrix.tsv`
- `results/Add_26/Fig_4/fig4def_spatial_labels.tsv`

## 8. Expected figure outputs

- `figures/Add_26/Fig_4/Fig4A_crc_workflow.pdf`
- `figures/Add_26/Fig_4/Fig4B_crc_structural_domains.pdf`
- `figures/Add_26/Fig_4/Fig4B_crc_full_domains_supplement.pdf`
- `figures/Add_26/Fig_4/Fig4C_crc_domain_programs.pdf`
- `figures/Add_26/Fig_4/Fig4C_crc_domain_programs_full_matrix.pdf`
- `figures/Add_26/Fig_4/Fig4D_crc_tumor_domains.pdf`
- `figures/Add_26/Fig_4/Fig4E_crc_tme_a.pdf`
- `figures/Add_26/Fig_4/Fig4F_crc_tme_b.pdf`

## 9. Visual grammar

- Tumor 相关域使用同一色系
- TME 相关域使用另一色系
- 背景组织图层使用低对比灰阶
- 所有 spatial panel 要有 scale bar
- 所有 text label 要避免遮挡主体区域

## 10. Validation checklist

- 主图是否摆脱 42 色 legend
- `program -> domain` 逻辑是否在图中可见
- Panel C 是否仍然过宽或过密
- D/E/F 是否共享统一空间引导
- 新 Python 脚本是否移除了绝对路径依赖

## 11. Priority and difficulty

- 优先级：`Very High`
- 设计难度：`High`
- 建议工期：`5 to 7 days`
