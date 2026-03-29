# Web Design Deployment Notes

## 部署边界

- `site/` 可作为静态前端部署。
- `backend/` 作为 Python API 部署。
- `data/` 需要独立持久化。

## 推荐打包内容

- `site/`
- `backend/`
- `docs/`
- `data/`
- `README.md`
- `AGENT.md`
- `MEMORY.md`

## 部署要求

- 激活 `gpd_web` 后运行 `bash web_design/scripts/run_backend.sh`。
- 部署前按需重建站点数据资产：
  - `bash web_design/scripts/with_project_cache.sh python web_design/scripts/export_browser_reference.py`
  - `bash web_design/scripts/with_project_cache.sh python web_design/scripts/export_disease_reference.py`
  - `bash web_design/scripts/with_project_cache.sh python web_design/scripts/prepare_labeled_pbmc_expression_demo.py`
  - `bash web_design/scripts/with_project_cache.sh python web_design/scripts/export_expression_demo.py`
- `data/uploads/`、`data/derived/`、`data/cache/` 和 `data/exports/` 应作为运行时持久目录管理。
