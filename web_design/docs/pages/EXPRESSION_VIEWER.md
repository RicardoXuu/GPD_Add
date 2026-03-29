# Expression Viewer Page Specification

## 页面职责

- 用户上传一个标准 `AnnData` `.h5ad` 文件。
- 检测 `spatial` 或 `X_umap` 坐标。
- 为该数据集一次性准备 `program x cell` 缓存矩阵。
- 在前端切换 program 时直接读取缓存结果，并以二维图展示。
- 如果存在 `annotation` 分类列，则追加 annotation summary。

## 输入合同

- `adata.X` 必须存储未经标准化的原始表达矩阵（counts）。
- `adata.var_names` 建议为基因 `Symbol`。
- 必须满足以下之一：
  - `adata.obsm["spatial"]`
  - `adata.obsm["X_umap"]`
- 可选：
  - `adata.obs["annotation"]`，且为 `category`

## 首屏结构

- 左侧上传与数据检查面板
- 中央二维表达图画布
- 下方 summary、annotation group、matched genes 面板

## 计算逻辑约束

- program score 参考现有 Fig2 中的 weighted geneset expression 思路。
- 先使用 program gene 的显式权重。
- spatial 坐标优先级高于 UMAP。
- 站点实现使用每个 program 前 30 个 genes，并以 `sample_num` 作为主权重；当有效权重和为 0 时使用等权重。
- 后端只接受 `adata.X` 中的 count-like 矩阵作为打分输入；在此基础上执行 `scanpy.pp.normalize_total(target_sum=1e4)` 和 `scanpy.pp.log1p`，再基于标准化后的矩阵计算 program score。
- 用户上传后，后端先为该数据集准备一次 `program x cell` 临时缓存矩阵；之后前端切换 program 时只读取缓存，不重复读取 `h5ad`。
- 返回值为 plot-ready JSON 点位 payload，便于前端直接渲染二维表达分布。

## 程序表达水平计算方法

本方法用于在用户上传的单细胞或空间转录组 `AnnData (.h5ad)` 数据中，估计每个基因程序在单个细胞或 spot 中的相对表达强度，并将其投影到 `UMAP` 或 `spatial` 坐标上进行可视化。

### 1. 输入数据与矩阵选择

对于每个上传数据集，后端首先读取 `AnnData` 对象，并检查 `adata.X` 是否为 count-like 表达矩阵。

当前合同要求：

- `adata.X` 必须是非负矩阵
- 非零值应保持整数计数特征
- 不再将 `adata.raw` 的存在或形状对齐视为可直接打分的充分条件

若 `adata.X` 不满足上述条件，则后端拒绝执行程序打分，并要求用户先将未经标准化的 counts 写入 `adata.X`。

因此，打分矩阵定义为：

\[
X = adata.X
\]

其中，`X` 的行对应细胞或 spot，列对应基因。

### 2. 表达矩阵标准化

在计算程序分数之前，先对选定表达矩阵进行标准化处理。当前实现采用 `Scanpy` 的标准流程：

1. `scanpy.pp.normalize_total(target_sum=1e4)`
2. `scanpy.pp.log1p()`

记标准化后的表达矩阵为 \(\tilde{X}\)。

因此，后续程序分数并非直接基于原始 counts，而是基于每个细胞总量归一化并 `log` 转换后的表达值。

### 3. 程序基因集合定义

每个基因程序使用其参考库中按重要性排序的前 `30` 个基因作为打分基因集合。对每个基因 \(g_i\)，保留以下属性：

- `symbol`
- `rank`
- `sample_num`
- `degree`

当前数值打分仅使用 `sample_num` 作为权重来源；`rank` 和 `degree` 用于记录与展示，不直接参与表达分数计算。

### 4. 基因匹配规则

对于程序中的每个基因符号，按以下顺序与数据集的 `var_names` 匹配：

1. 精确匹配
2. 若精确匹配失败，则进行大写无歧义匹配

只有在大写匹配对应唯一基因时，才接受该匹配结果。若一个程序在当前数据集中没有任何基因成功匹配，则该程序记为 `empty_match`，其分数向量置为 0。

### 5. 权重归一化

设某一程序在当前数据集中成功匹配到的基因为 \(g_1, g_2, \dots, g_k\)，其原始权重来自参考库中的 `sample_num`：

\[
a_i = sample\_num(g_i)
\]

对这些成功匹配的基因重新归一化：

\[
w_i = \frac{a_i}{\sum_{j=1}^{k} a_j}
\]

若 \(\sum a_j \le 0\)，则退化为等权重：

\[
w_i = \frac{1}{k}
\]

因此，实际打分仅依赖于当前数据集中真实匹配上的程序基因。

### 6. 程序表达分数计算

对于细胞或 spot \(c\)，某一程序 \(p\) 的表达分数定义为其匹配基因标准化表达的加权和：

\[
Score(c,p) = \sum_{i=1}^{k} w_i \cdot \tilde{X}_{c,g_i}
\]

其中：

- \(k\) 为该程序在当前数据集中成功匹配到的基因数
- \(w_i\) 为归一化后的 `sample_num` 权重
- \(\tilde{X}_{c,g_i}\) 为标准化后矩阵中细胞 \(c\) 对基因 \(g_i\) 的表达值

因此，当前方法本质上是一个基于标准化表达矩阵的加权基因集表达分数。

### 7. 坐标与可视化

程序分数计算完成后，将每个细胞或 spot 的分数投影到二维坐标中展示。坐标选择规则为：

- 若 `adata.obsm["spatial"]` 存在，则优先使用 `spatial`
- 否则使用 `adata.obsm["X_umap"]`

前端显示的是每个点的二维坐标与对应的程序分数，不改变分数本身。

### 8. Annotation 分组汇总

若 `adata.obs["annotation"]` 存在且可解释为分类变量，则进一步计算每个注释组内的程序表达汇总。对于每个 annotation group，返回：

- `n_obs`
- `mean_score`
- `median_score`

其中：

\[
mean\_score(group,p) = \frac{1}{n}\sum_{c \in group} Score(c,p)
\]

\[
median\_score(group,p) = median \{ Score(c,p) \mid c \in group \}
\]

这些统计量用于展示某个程序在不同细胞类型或组织区域中的相对活跃程度。

### 9. 缓存策略

为避免在用户切换程序时重复读取大型 `h5ad` 文件，后端在数据集首次准备阶段一次性计算全部程序的分数矩阵，并将结果缓存为 `program x cell` 的 HDF5 文件。因此，后续切换程序时只需读取对应程序的一行分数，而不再重新扫描原始表达矩阵。

### 10. 边界情况处理

若某程序在参考库中没有可用基因权重，则标记为 `missing_program_genes`。若某程序在当前数据集中没有匹配基因，则标记为 `empty_match`。上述两种情况均返回零分布结果，而不会导致页面或后端报错。

### 方法特点

该方法具有以下特点：

- 直接基于用户上传数据计算
- 兼容单细胞与空间转录组
- 先标准化，再打分，避免直接使用原始 counts
- 计算简单稳定，便于缓存和网页交互
- 适合用于程序表达分布可视化和 annotation 分组比较

## 真实上传流程

### 页面状态机

1. `idle`
   - 页面只附着默认示例数据或尚未选择文件。
2. `file_selected`
   - 用户已选中本地 `.h5ad`，但尚未运行 inspect。
3. `inspecting`
   - 后端保存文件并检查矩阵、坐标和 annotation 合同。
4. `inspect_ready`
   - 文件通过基础检查，前端持有 `upload_id`。
5. `preparing`
   - 后端单次加载该数据集并准备 `program x cell` 缓存矩阵。
6. `ready`
   - 前端切换任意 program 时只读取缓存，不再重复扫描 `h5ad`。
7. `failed`
   - inspect 或 prepare 任一阶段失败，页面显示明确错误并保留重新上传入口。

### 用户动作

- 选择文件
- 点击 `Inspect file`
- inspect 通过后，前端自动进入 `prepare`
- prepare 完成后，前端自动加载当前 program
- 之后用户切换 program、切换坐标偏好、查看 group summary，均不触发重新准备数据集

## 实际使用合同

### 上传合同

- 页面一次只附着一个活动数据集。
- 文件类型固定为 `.h5ad`。
- 后端必须返回一个稳定 `upload_id`，后续所有 prepare / view 请求都基于该 ID。
- 后端不得在 program 切换时重新读取原始 `.h5ad`。

### Inspect 合同

inspect 阶段必须完成以下检查并返回结构化结果：

- `filename`
- `upload_id`
- `n_obs`
- `n_vars`
- `matrix_source`
- `score_transform`
- `available_coordinates`
- `selected_coordinate`
- `annotation`
- `var_name_preview`
- `annotation_note`

inspect 必须在以下情况直接失败：

- 文件不是合法 `.h5ad`
- `adata.obsm` 中既无 `spatial` 也无 `X_umap`
- 主矩阵或 `raw` 存在无法读取的形状错误

### Prepare 合同

prepare 阶段必须：

- 单次加载 `h5ad`
- 单次构建 gene lookup
- 单次写出 `program_scores.h5`
- 为全部 program 写出状态

prepare 结果至少包含：

- `program_count`
- `ready_program_count`
- `empty_match_program_count`
- `missing_weight_program_count`
- `dataset_summary`

### Program view 合同

单个 program 的视图请求必须只读缓存，不做新的全局计算。

返回值至少包含：

- `program_id`
- `cache_status`
- `dataset_summary`
- `gene_match`
- `score_summary`
- `annotation_score_summary`
- `plot_payload`

### 空匹配合同

- 若某个 program 在当前数据集里没有匹配基因，则必须返回 `empty_match`
- 页面仍显示坐标图，但 score 为零分布
- 不允许因单个 program 不匹配而导致整个页面报错

## 前端交互合同

- `Inspect file` 是唯一的上传入口动作。
- `Refresh cache` 只对当前活动数据集生效，不重复上传文件。
- 当前活动数据集必须在页面上持续可见：
  - 文件名
  - 坐标类型
  - matrix source
  - annotation 状态
- 当前页面必须明确区分：
  - default demo
  - live uploaded dataset
- 如果后端不可达，页面必须直接说明：
  - 上传不可用
  - cache 准备不可用
  - program 视图不可用

## 目录合同

- 上传文件：
  - `web_design/data/uploads/{upload_id}.h5ad`
- inspect 输出：
  - `web_design/data/derived/expression_runs/{upload_id}/inspect.json`
- prepare 元信息：
  - `web_design/data/derived/expression_runs/{upload_id}/prepare.json`
- 主缓存：
  - `web_design/data/derived/expression_runs/{upload_id}/program_scores.h5`

## 首个生产目标

- 支持用户从网页端上传单个 `.h5ad`
- inspect、prepare、view 三阶段稳定跑通
- 切换 program 时不重复读取 `.h5ad`
- 页面能明确区分成功、失败、empty-match 和 backend-unavailable 四类状态

## 非目标

- 不支持一次上传多个数据集。
- 不提供 cellxgene 全量功能。

## 运行合同

- 前端保留 `Inspect file` 与 `Refresh cache` 控件；一次 inspect 成功后，站点会为该数据集准备一份可复用的 program cache。
- 后端核心函数已可对单个 `h5ad` 完成检测、缓存准备和缓存读取；表达打分仅接受 `adata.X` 中的 count-like 矩阵。
- program score 的实际计算使用选定矩阵经 `scanpy.pp.normalize_total(target_sum=1e4)` 和 `scanpy.pp.log1p` 标准化后的结果，而不是直接对原始计数做加权求和。
- 表达页标准示例数据必须满足：`adata.X` 为 counts、存在 `X_umap` 或 `spatial`、并且包含来源文件提供的明确 annotation。
- 当前默认 PBMC demo 使用 `GSM6416058_RNA_PBMC.h5ad` 的 9000-cell 分层子集，来源 annotation 来自源文件 `cell_type`，原始 counts 保留在 `adata.X`。
- 表达页默认 demo 通过固定 upload id 依次调用 `/api/expression/prepare` 和 `/api/expression/program/{upload_id}/{program_id}`。
- 当某个 program 在当前数据集里没有匹配基因时，站点返回 `empty_match` 状态和零分布坐标图，而不是报错中断页面。
- 站点后端推荐在 `gpd_web` 环境中运行。
