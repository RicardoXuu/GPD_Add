# GPD Website Backend Architecture

## 1. 目标

后端为三类任务服务：

1. 浏览页读取程序基础信息和跨页面跳转上下文。
2. 表达查看页处理单个 `h5ad` 上传、坐标检测、program score 计算和结果缓存。
3. GWAS 页读取程序与 trait 的关联结果并返回统一结构。

## 2. 服务分层

### 2.1 Browser service

- 输入：
  - `program_id`
  - `gene`
  - `context`
- 输出：
  - 程序摘要
  - 代表性 gene / module / tissue
  - 跨页面 deep link

### 2.2 Expression service

- 输入：
  - 单个 `.h5ad`
  - 可选目标 `program_id`
- 检测：
  - 优先 `adata.obsm["spatial"]`
  - 否则 `adata.obsm["X_umap"]`
  - 可选 `adata.obs["annotation"]`，且必须为 `category`
- 计算：
  - program gene 权重打分
  - 单细胞或 spot 级 score
  - annotation 分组 summary
- 输出：
  - 数据集元信息
  - 坐标类型
  - program score vector
  - annotation summary

### 2.3 GWAS service

- 输入：
  - `program_id`
  - 可选 `trait`、`system`、`disease group`
- 输出：
  - program-trait 关联表
  - trait summary
  - 关联解释性字段

## 3. 数据目录职责

- `data/reference/browser/`
  - 浏览页依赖的 program 元数据和轻量导出表。
- `data/reference/disease/`
  - 疾病页使用的 Fig5-derived program-trait 参考表与站点导出物。
- `site/assets/data/`
  - 静态前端直接加载的站点内嵌资产，包括 browser、expression demo 和 disease 参考数据。
- `data/uploads/`
  - 用户上传的 `h5ad` 原文件暂存。
- `data/derived/expression_runs/`
  - 表达计算结果和缓存。
- `data/derived/gwas_views/`
  - 预聚合的 GWAS 页面缓存。
- `data/cache/`
  - 中间对象或会话级缓存。
- `data/exports/`
  - 用户导出的图和结果表。

## 4. API 设计原则

- 响应统一返回 `status`、`message`、`payload`。
- 对上传和计算任务明确返回 `scaffold`、`pending`、`ready` 或 `failed`。
- 不把长段模型文本直接塞进主接口；结构化字段优先，长文本作为可选补充。

## 5. 当前阶段

当前后端属于 `partial implementation`：

- Browser 侧已有真实 GPD 参考数据清单和 detail 读取层，且静态前端页面已改为直接加载站点内嵌 browser 资产。
- Expression 侧已经实现：
  - 单个 `.h5ad` 上传保存
  - `spatial` / `X_umap` 检测
  - categorical `annotation` 检测
  - 基于 program top genes 的加权 expression score 计算
  - plot-ready 点位 payload 和 annotation group summary 输出
- Expression 静态页当前还附带一个 bundled sample projection，用于在未启动 API 时保留真实 program-expression 示例。
- GWAS 侧已经有真实 Fig5 表的静态站点导出，但后端 API 仍未同步升级到同等的数据服务层。
- 运行 FastAPI 服务前，仍需在目标环境安装 `fastapi`、`uvicorn` 和 `python-multipart`。
