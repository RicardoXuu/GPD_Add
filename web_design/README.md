# GPD Web Design Workspace

本目录是 `GPD` 多页面网站的独立开发子项目。

目标不是替代 `src/Add_26/Fig_6` 的论文级浏览器构建链，而是在仓库内部建立一套可持续维护、可整体打包、可迁移到 Linux 服务器运行的网站工程骨架。

## 当前状态

- `archive/fig6_browser_freeze_20260326/`
  - 冻结保存 2026-03-26 之前的 Fig6 浏览器源码、浏览器数据库和离线交付包。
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
- 浏览页、疾病页和 expression sample 现在都已导出到 `site/assets/data/`，因此静态前端本身不再依赖仓库外部相对路径才能读到真实站点数据。
- 当前 bundled expression sample 使用 `GSM7048570_pbmc_seq.h5ad`。原始文件保存在 `data/reference/expression/raw/`，标准化后的 demo 文件保存在 `data/reference/expression/processed/`，并通过 `scripts/prepare_labeled_pbmc_expression_demo.py` 生成站点可直接读取的 inspect 与 score 结果。
- 旧版 Fig6 浏览器快照只作为归档层，默认不进入正式线上包。

## 相关入口

- [web_design/AGENT.md](AGENT.md)
- [web_design/MEMORY.md](MEMORY.md)
- [web_design/docs/SITE_ARCHITECTURE.md](docs/SITE_ARCHITECTURE.md)
- [web_design/docs/BACKEND_ARCHITECTURE.md](docs/BACKEND_ARCHITECTURE.md)
