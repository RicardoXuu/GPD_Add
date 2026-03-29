# Expression Viewer Page Specification

## 页面职责

- 用户上传一个标准 `AnnData` `.h5ad` 文件。
- 检测 `spatial` 或 `X_umap` 坐标。
- 为该数据集一次性准备 `program x cell` 缓存矩阵。
- 在前端切换 program 时直接读取缓存结果，并以二维图展示。
- 如果存在 `annotation` 分类列，则追加 annotation summary。

## 输入合同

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
- 用户上传后，后端先为该数据集准备一次 `program x cell` 临时缓存矩阵；之后前端切换 program 时只读取缓存，不重复读取 `h5ad`。
- 返回值为 plot-ready JSON 点位 payload，便于前端直接渲染二维表达分布。

## 真实上传流程

### 页面状态机

1. `idle`
   - 页面只附着 bundled demo 或尚未选择文件。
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
  - bundled demo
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
- 后端核心函数已可对单个 `h5ad` 完成检测、缓存准备和缓存读取，并且在 `adata.raw` 存在时优先用 raw counts 作为 program score 的基因宇宙。
- 表达页标准示例数据为 `GSM7048570_pbmc_seq.h5ad`。
- 该 demo 数据自带 `X_umap`、raw counts 和来源文件中的 `celltype` 标签；站点将 `celltype` 复制到 `obs["annotation"]` 以驱动表达页的 group summary 和统一前端合同。
- 该文件的 `raw` 对象在现有 AnnData 解析结果中存在行数不一致问题，因此站点对该示例数据使用 `adata.X` 进行缓存准备。
- 表达页默认 demo 通过默认 upload id `demo_pbmc_labeled_gsm7048570` 依次调用 `/api/expression/prepare` 和 `/api/expression/program/{upload_id}/{program_id}`。
- 当某个 program 在当前数据集里没有匹配基因时，站点返回 `empty_match` 状态和零分布坐标图，而不是报错中断页面。
- 站点后端推荐在 `gpd_web` 环境中运行。
