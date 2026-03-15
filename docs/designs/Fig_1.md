# Figure 1 Design Spec

## 1. Figure mission

Figure 1 必须完成三件事：

1. 用最短路径解释 GPD 是如何从公开单细胞数据集构建出来的。
2. 让审稿人直观看到资源覆盖面，而不是被装饰性元素分散注意力。
3. 让 `top100 programs` 的结构关系和 immune 代表性模式一眼可读。

这是全稿第一印象图，允许信息密度高，但不允许逻辑跳步。

## 2. Deep Chat synthesis used here

来自三轮 Deep Chat 的有效要求已经固定为：

- Workflow 不能只做示意，必须暴露关键参数和判定节点。
- 人体剪影不是有效统计图，应替换为比较型图形。
- 相似度热图要把类别边界、排序规则和放大重点显式化。
- 主图只保留结论级信息，完整标签和长尾 program 可以转补图或表。
- 这张图必须体现资源稿和方法学稿的双重属性。

## 3. Existing code baseline

当前可复用的旧脚本主要是：

- `src/Fig_1/Fig1C_program_tissue_distribution.R`
- `src/Fig_1/Fig1C_top100_programs_heatmap.R`
- `src/Fig_1/Fig1C_top100_programs_heatmap_Part1.R`
- `src/Fig_1/Fig1C_top100_programs_heatmap_Part2.R`
- `src/Fig_1/Fig1C_top100_programs_heatmap_Part3.R`
- `src/Fig_1/Fig1C_top100_programs_heatmap_Part4.R`
- `src/Fig_1/Fig1C_top100_programs_heatmap_Part5.R`
- `src/Fig_1/get_top100_jac.py`
- `src/Fig_1/get_endothelial_cell _programs_jac.py`

判断：

- 热图和器官统计逻辑可部分复用。
- 现有 workflow 需要在 `src/old/Fig1/0_6_workflow_plot.R` 的基础上重做，不建议继续堆补丁。

## 4. Chosen figure structure

### Panel A

- 主题：`Dataset -> Network -> Module -> Program -> Dictionary`
- 形式：双层流程图
- 上层：输入与产物
- 下层：关键参数和筛选规则
- 必显式写出：
  - subset 形成逻辑
  - 网络构建方法
  - 模块识别与过滤
  - program 合并使用的相似度与显著性
  - hub genes 的定义口径

### Panel B

- 主题：器官覆盖度与资源规模
- 形式：双条形图
- 左：每器官 `network count`
- 右：每器官 `program count`
- 补充浅灰文字：
  - dataset count
  - cell coverage 或纳入细胞数
- 主图颜色只按系统级分类，不做器官级彩虹配色

### Panel C

- 主题：top100 programs 的相似度结构
- 形式：主热图 + immune inset
- 主热图要求：
  - 顶部 annotation bar 标出大类
  - 清晰写出排序规则
  - 在大类旁标注 program 数量
- immune inset 要求：
  - 只标注代表性 10 到 15 个 program
  - 其余 program 留编号或移至补表

## 5. Panel-level redesign targets

### 5.1 Panel A workflow

- 当前问题：
  - 信息链完整但缺乏参数节点
  - 更像示意图，不像方法学资源图
- 最终目标：
  - 审稿人仅看 Panel A 就知道这不是拍脑袋整合
  - 能直接指导 Methods 对应段落重写
- 设计判断：
  - 使用扁平、规整、可对齐的流程框
  - 不使用过多渐变、阴影和装饰箭头

### 5.2 Panel B organ coverage

- 当前问题：
  - 人体剪影信息产出低
  - 无排序、无覆盖注释
- 最终目标：
  - 审稿人能立刻回答“哪个器官贡献最多”
  - 读者能看出 program 规模与 network 规模是否一致
- 设计判断：
  - 用排序条形图替代图形装饰
  - 只保留系统级色块，器官信息交给坐标轴文本

### 5.3 Panel C similarity heatmap

- 当前问题：
  - 色差弱，块状结构不够突出
  - immune 放大仍然过密
- 最终目标：
  - 让 program 之间的模块化结构在单栏预览下可辨认
  - 让 immune 局部从“标签堆叠”变成“代表性模式展示”
- 设计判断：
  - 首选 `ComplexHeatmap`
  - 可以对 Jaccard 做 `sqrt` 或其他单调变换后映射颜色，但必须在图注中说明

## 6. Code landing plan

建议新代码落在 `src/Add_26/Fig_1/`：

- `F1_01_prepare_top100_similarity.py`
  - 读取原始 top100 program / module overlap 数据
  - 输出标准化矩阵与 program annotation 表
- `F1_02_workflow_schematic.R`
  - 只负责生成 Panel A 的流程图
- `F1_03_organ_coverage_summary.R`
  - 汇总 network/program/dataset/cell coverage
  - 输出 Panel B 数据表和图
- `F1_04_top100_similarity_heatmap.R`
  - 用统一色标生成主热图和 immune inset

判断：

- 数据预处理可以少量 Python，最终主图建议在 R 中统一风格完成。

## 7. Expected source tables

- `results/Fig_1/fig1a_workflow_nodes.tsv`
- `results/Fig_1/fig1b_organ_summary.tsv`
- `results/Fig_1/fig1c_similarity_matrix.tsv`
- `results/Fig_1/fig1c_program_annotation.tsv`
- `results/Fig_1/fig1c_immune_inset_programs.tsv`

## 8. Expected figure outputs

- `figures/Fig_1/Fig1A_workflow.pdf`
- `figures/Fig_1/Fig1B_organ_coverage.pdf`
- `figures/Fig_1/Fig1C_top100_similarity.pdf`
- `figures/Fig_1/Fig1_preview.png`

## 9. Visual grammar

- 主字体：Arial 或 Helvetica
- 最小字号：不低于 7 pt
- 线宽：0.5 到 0.75 pt
- 热图色标：低值浅、结构块明显、避免高饱和荧光色
- 系统级颜色需与全稿其他图保持一致

## 10. Validation checklist

- Workflow 是否显式暴露参数节点
- 器官统计是否可直接比较大小
- 热图是否明确排序规则
- immune inset 是否只保留代表性标签
- 源数据表是否足以独立重画

## 11. Priority and difficulty

- 优先级：`High`
- 设计难度：`Medium`
- 建议工期：`3 to 5 days`
