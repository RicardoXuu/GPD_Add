# GPD Website Backend Architecture

## 1. 目标

后端为三类任务服务：

1. 浏览页读取程序基础信息和跨页面跳转上下文。
2. 表达查看页处理单个 `h5ad` 上传、坐标检测、program score 计算和结果缓存。
3. 程序注释读写、live annotation 调用和兼容旧 Fig6 注释入口。
4. GWAS 页读取程序与 trait 的关联结果并返回统一结构。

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
-  - `upload_id`
-  - 可选目标 `program_id`
- 检测：
  - 优先 `adata.obsm["spatial"]`
  - 否则 `adata.obsm["X_umap"]`
  - 可选 `adata.obs["annotation"]`，且必须为 `category`
- 计算：
  - program gene 权重打分
  - 一次性准备 `program x cell` 缓存矩阵
  - 从缓存读取单个 program 的 score row
  - annotation 分组 summary
- 输出：
  - 数据集元信息
  - 坐标类型
  - program score vector
  - annotation summary

### 2.2.1 Expression 上传生命周期

网站端真实上传流程固定为：

1. `inspect`
   - 保存用户上传文件
   - 检查坐标、annotation、matrix source
   - 返回 `upload_id`
2. `prepare`
   - 针对该 `upload_id` 一次性准备 `program x cell` 缓存
   - 写出 `prepare.json` 和 `program_scores.h5`
3. `program view`
   - 根据 `upload_id + program_id` 读取缓存行
   - 返回 plot-ready payload

后端不得把“切换 program”设计成重新读取整个 `h5ad` 的触发器。

### 2.3 GWAS service

- 输入：
  - `program_id`
  - 可选 `trait`、`system`、`disease group`
- 输出：
  - program-trait 关联表
  - trait summary
  - 关联解释性字段

### 2.4 Annotation service

- 主实现：
  - `web_design/backend/app/services/annotation.py`
- 主数据路径：
  - `web_design/data/reference/browser/annotations/`
- 输入：
  - `program_id`
  - `provider`
  - `model`
  - 可选 `api_key`
- 输出：
  - 结构化 annotation 记录
  - markdown 解释文本
  - live annotation API 返回体
- 兼容层：
  - `src/Add_26/Fig_6/f6_annotation_common.py`
  - `src/Add_26/Fig_6/F6_02_generate_program_annotations.py`
  - `src/Add_26/Fig_6/F6_03_annotation_service.py`
  - 旧路径仍可调用，但只作为转发入口，不再承载主实现

## 3. 数据目录职责

- `data/reference/browser/`
  - 浏览页依赖的 program 元数据和轻量导出表。
- `data/reference/browser/annotations/`
  - 浏览页 stored annotation 和 provider catalog 的主写入位置。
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
- 对上传和计算任务明确返回可判读的状态字段，例如 `ready`、`failed`、`not_found` 或 `pending_implementation`。
- 不把长段模型文本直接塞进主接口；结构化字段优先，长文本作为可选补充。
- 对表达页而言，`inspect` 与 `prepare` 只执行一次；program 切换通过缓存读取完成。

### Expression API 合同

- `POST /api/expression/inspect`
  - 输入：单个 `.h5ad`
  - 输出：`upload_id` 和 inspect 元信息
- `POST /api/expression/prepare`
  - 输入：`upload_id`
  - 输出：prepare 汇总和数据集摘要
- `GET /api/expression/program/{upload_id}/{program_id}`
  - 输入：`upload_id`、`program_id`、可选坐标偏好
  - 输出：单个 program 的缓存视图

后续如需扩展生产运行时，可继续增加：

- `GET /api/expression/status/{upload_id}`
- `DELETE /api/expression/upload/{upload_id}`
- `GET /api/expression/uploads`

### Annotation API 合同

- `POST /api/annotate`
  - 输入：`provider`、`model`、`program_id`、可选 `api_key`、可选 `save_record`
  - 输出：annotation `record`
  - 返回同时保留：
    - 站点主合同字段：`status`、`message`、`payload`
    - 旧浏览页兼容字段：`ok`、`saved`、`record`

## 5. 实现说明

- Browser 侧已有真实 GPD 参考数据清单和 detail 读取层，且静态前端页面已改为直接加载站点内嵌 browser 资产。
- Annotation 侧的主实现和主数据路径已经迁入 `web_design`：
  - 主逻辑：`web_design/backend/app/services/annotation.py`
  - CLI：`web_design/scripts/generate_program_annotation.py`
  - 服务启动：`web_design/scripts/run_annotation_service.py`
  - 主数据目录：`web_design/data/reference/browser/annotations/`
  - 旧 `Add_26/Fig_6` 路径保留为兼容转发层，避免现有网页和旧工作流立即失效
- Expression 侧已经实现：
  - 单个 `.h5ad` 上传保存
  - `spatial` / `X_umap` 检测
  - categorical `annotation` 检测
  - 基于 program top genes 的加权 expression score 计算
  - 单文件、单次加载的 `program x cell` HDF5 缓存准备
  - 缓存读取式 plot-ready 点位 payload 和 annotation group summary 输出
- Expression 页内置一个标准 PBMC 示例数据集，便于站点启动后直接触发 inspect 与 score 流程。
- GWAS 侧已经有真实 Fig5 表的静态站点导出；后端接口提供 program 级数据合同和来源说明。
- FastAPI 服务运行依赖由 `web_design/env/gpd_web.yml` 定义，推荐通过 `bash web_design/scripts/run_backend.sh` 启动。
- 表达页生产逻辑以“上传一次、准备一次、缓存读取多次”为核心原则；任何后续改动都不应退回到每次切换 program 重新读取整个 `h5ad` 的模式。
