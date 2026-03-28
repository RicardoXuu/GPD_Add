# GPD Web Design Workspace

本目录是 `GPD` 多页面网站的独立开发子项目。

目标不是替代 `src/Add_26/Fig_6` 的论文级浏览器构建链，而是在仓库内部建立一套可持续维护、可整体打包、可迁移到 Linux 服务器运行的网站工程骨架。

## 当前状态

- `archive/fig6_browser_freeze_20260326/`
  - 冻结保存 2026-03-26 之前的 Fig6 浏览器源码、浏览器数据库和离线交付包。
- `env/`
  - 网站专用 Conda 环境配置。`gpd_web` 负责 FastAPI、AnnData、expression 计算和前端本地检查，不再依赖 `m6a_c`。
- `site/`
  - 新网站前端，包含四个页面：首页、展示页、表达页、疾病页。
- `backend/`
  - Python 后端接口，当前已实现 expression 计算核心，GWAS API 仍待补齐。
- `docs/`
  - 网站总架构、页面规格、后端规格和维护文档。
- `data/`
  - 新网站专用数据目录，区分参考数据、上传数据、派生结果、缓存和导出。
- `scripts/`
  - 打包和维护脚本。

## 目录原则

- 网站相关的新文档、新脚本、新前端、新后端和新数据合同统一落在 `web_design/`。
- 原 `src/Add_26/Fig_6` 继续作为 Fig6 论文资源浏览器的生成链保留，不再作为多页面网站的主开发目录。
- 需要跨越分析层与网站层的数据时，应通过显式导出文件或 manifest 连接，不直接耦合旧脚本的内部状态。

## 打包原则

- 网站交付默认打包 `site/`、`backend/`、`docs/`、`data/`、`README.md`、`AGENT.md` 和 `MEMORY.md`。
- 当前仓库只追踪网站代码、文档、脚本和轻量结构文件；`archive/`、运行缓存、上传文件、导出包、站点静态数据资产和大体积参考数据改为本地保留，不再进入 Git。
- 浏览页、疾病页和 expression sample 的站点资产需要通过 `scripts/` 下的导出脚本在本地重新生成，再放入 `site/assets/data/` 供静态页面读取。
- 当前 bundled expression sample 使用 `GSM7048570_pbmc_seq.h5ad`。原始文件和标准化 demo 文件都保存在本地 `data/reference/expression/` 下，并通过 `scripts/prepare_labeled_pbmc_expression_demo.py` 与 `scripts/export_expression_demo.py` 生成站点可直接读取的 inspect 与 score 结果。
- 旧版 Fig6 浏览器快照只作为归档层，默认不进入正式线上包。

## 环境与重建

- 先安装网站专用环境：
  - `bash web_design/env/install_gpd_web.sh`
- 激活：
  - `conda activate gpd_web`
- 需要恢复本地站点数据时，依次运行：
  - `python web_design/scripts/export_browser_reference.py`
  - `python web_design/scripts/export_disease_reference.py`
  - `python web_design/scripts/prepare_labeled_pbmc_expression_demo.py`
  - `python web_design/scripts/export_expression_demo.py`
- 启动后端：
  - `uvicorn web_design.backend.app.main:app --reload --host 127.0.0.1 --port 8000`

## 相关入口

- [web_design/AGENT.md](AGENT.md)
- [web_design/MEMORY.md](MEMORY.md)
- [web_design/docs/SITE_ARCHITECTURE.md](docs/SITE_ARCHITECTURE.md)
- [web_design/docs/BACKEND_ARCHITECTURE.md](docs/BACKEND_ARCHITECTURE.md)
