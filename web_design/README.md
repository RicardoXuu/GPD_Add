# GPD Web Design Workspace

本目录是 `GPD` 多页面网站的独立开发子项目。

本目录用于维护一套可持续开发、可整体打包、可迁移到 Linux 服务器运行的 `GPD` 网站工程。

## 工作区组成

- `archive/fig6_browser_freeze_20260326/`
  - 冻结保存 2026-03-26 之前的 Fig6 浏览器源码、浏览器数据库和离线交付包。
- `env/`
  - 网站专用 Conda 环境配置。`gpd_web` 负责 FastAPI、AnnData、expression 计算和前端本地检查。
- `site/`
  - 新网站前端，包含四个页面：首页、展示页、表达页、疾病页。
- `annotation_eval/`
  - 独立的程序注释评估子站点，单独比较同一程序在不同模型下的 stored annotation，不影响主 Display 页。
  - 同时支持 chat-only 工作流：导出标准 prompt，人工粘贴到 ChatGPT / Claude，再把返回 JSON 导回评估页。
- `backend/`
  - Python 后端接口，负责浏览、表达和疾病相关数据服务。
- `docs/`
  - 网站总架构、页面规格、后端规格和维护文档。
- `data/`
  - 新网站专用数据目录，区分参考数据、上传数据、派生结果、缓存和导出。
- `scripts/`
  - 打包和维护脚本。

## 目录原则

- 网站相关的新文档、新脚本、新前端、新后端和新数据合同统一落在 `web_design/`。
- 如果某个实验性页面只服务于内部评估，不应挤进主站 `site/` 合同；优先使用类似 `annotation_eval/` 这样的独立子树保存页面、数据和脚本。
- `src/Add_26/Fig_6` 保留 Fig6 论文资源浏览器的生成链；多页面网站开发在 `web_design/` 内完成。
- 程序注释的主实现已迁入 `web_design/backend/app/services/annotation.py`；`src/Add_26/Fig_6/` 下仅保留兼容入口。
- 需要跨越分析层与网站层的数据时，应通过显式导出文件或 manifest 连接，不直接耦合旧脚本的内部状态。

## 打包原则

- 网站交付默认打包 `site/`、`backend/`、`docs/`、`data/`、`README.md`、`AGENT.md` 和 `MEMORY.md`。
- Git 追踪网站代码、文档、脚本和轻量结构文件；`archive/`、运行缓存、上传文件、导出包、站点静态数据资产和大体积参考数据保留在本地工作区。
- 浏览页、疾病页和 expression sample 的站点资产需要通过 `scripts/` 下的导出脚本在本地重新生成，再放入 `site/assets/data/` 供静态页面读取。
- 程序注释的当前主数据位置为 `web_design/data/reference/browser/annotations/`，浏览页 annotation CLI 通过 `web_design/scripts/generate_program_annotation.py` 维护；旧 `data/Add_26/Fig_6/browser_db/annotations/` 仅作为兼容镜像保留。
- 多模型对照注释的独立评估数据保存在 `web_design/annotation_eval/data/`；该子站点的批处理脚本与静态 payload 导出脚本都位于 `web_design/annotation_eval/scripts/`。
- 网站标准 expression sample 必须满足：`adata.X` 存储未经标准化的 counts、存在 `X_umap` 或 `spatial`、并包含来源文件提供的明确 annotation。当前默认 PBMC demo 使用 `GSM6416058_RNA_PBMC.h5ad` 的 9000-cell 分层子集；原始文件和标准化 demo 文件保存在本地 `data/reference/expression/` 下，并通过 `scripts/prepare_labeled_pbmc_expression_demo.py` 与 `scripts/export_expression_demo.py` 生成站点可直接读取的 inspect 与 score 结果。
- Fig6 浏览器冻结快照用于归档和对照，不属于默认线上部署内容。

## 环境与重建

- 先安装网站专用环境：
  - `bash web_design/env/install_gpd_web.sh`
- 激活：
  - `conda activate gpd_web`
- 项目级缓存包装：
  - `bash web_design/scripts/with_project_cache.sh <command>`
- 需要恢复本地站点数据时，依次运行：
  - `bash web_design/scripts/with_project_cache.sh python web_design/scripts/export_browser_reference.py`
  - `bash web_design/scripts/with_project_cache.sh python web_design/scripts/export_disease_reference.py`
  - `bash web_design/scripts/with_project_cache.sh python web_design/scripts/prepare_labeled_pbmc_expression_demo.py`
  - `bash web_design/scripts/with_project_cache.sh python web_design/scripts/export_expression_demo.py`
- 启动后端：
  - `bash web_design/scripts/run_backend.sh`
  - 默认使用稳定的非 `reload` 模式
  - 仅在需要开发态热重载时再使用 `GPD_WEB_RELOAD=1 bash web_design/scripts/run_backend.sh`

## 相关入口

- [web_design/AGENT.md](AGENT.md)
- [web_design/MEMORY.md](MEMORY.md)
- [web_design/docs/SITE_ARCHITECTURE.md](docs/SITE_ARCHITECTURE.md)
- [web_design/docs/BACKEND_ARCHITECTURE.md](docs/BACKEND_ARCHITECTURE.md)
