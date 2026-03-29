# Expression Viewer Page Specification

## 页面职责

- 用户上传一个标准 `AnnData` `.h5ad` 文件。
- 检测 `spatial` 或 `X_umap` 坐标。
- 计算 program expression，并以二维图展示。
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
