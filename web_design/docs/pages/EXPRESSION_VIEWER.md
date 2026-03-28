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
- 右侧 program 选择与 summary 面板

## 计算逻辑约束

- program score 参考现有 Fig2 中的 weighted geneset expression 思路。
- 先使用 program gene 的显式权重。
- spatial 坐标优先级高于 UMAP。
- 当前第一版实现使用每个 program 前 30 个 genes，并以 `sample_num` 作为主权重；当有效权重和为 0 时回退到等权重。
- 当前返回的是 plot-ready JSON 点位 payload，便于前端直接渲染二维表达分布。

## 非目标

- 不支持一次上传多个数据集。
- 不提供 cellxgene 全量功能。

## 当前阶段

- 前端已经接入 `Inspect file` 与 `Run program score` 两步交互。
- 后端核心函数已可对单个 `h5ad` 完成检测和 program scoring，并且在 `adata.raw` 存在时优先用 raw counts 作为 program score 的基因宇宙。
- 当前静态站点附带的 bundled sample 已切换为 `GSM7048570_pbmc_seq.h5ad`。
- 该 demo 数据自带 `X_umap`、raw counts 和来源文件中的 `celltype` 标签；当前站点将 `celltype` 复制到 `obs["annotation"]` 以驱动表达页的 group summary 和统一前端合同。
- 该文件的 `raw` 对象在当前 AnnData 解析环境下存在行数不一致问题，因此站点会自动回退到 `adata.X` 进行 bundled demo scoring，而不是继续强行使用损坏的 `raw.X`。
- 完整 FastAPI 服务仍需在目标环境安装缺失依赖后再启动。
