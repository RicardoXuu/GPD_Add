# GPD Website Backend

本目录包含多页面网站的 Python 后端服务。

## 推荐环境

- 网站后端和 expression 计算默认使用 `web_design/env/gpd_web.yml`
- 安装脚本：
  - `bash web_design/env/install_gpd_web.sh`
- 激活后运行：
  - `conda activate gpd_web`
  - `bash web_design/scripts/run_backend.sh`
- 项目级缓存变量：
  - 由 `web_design/scripts/with_project_cache.sh` 管理，不写入 Conda 环境本身

## 已实现接口

- `GET /health`
- `GET /api/health`
- `GET /api/site/manifest`
- `GET /api/browser/manifest`
- `GET /api/browser/program/{program_id}`
- `POST /api/annotate`
- `POST /api/expression/inspect`
- `POST /api/expression/prepare`
- `POST /api/expression/score`
- `GET /api/expression/program/{upload_id}/{program_id}`
- `GET /api/gwas/program/{program_id}`

## 服务说明

- `browser`
  - 读取 GPD 浏览参考数据，返回 program manifest 和 detail。
- `annotation`
  - 读取和写入 `web_design/data/reference/browser/annotations/` 下的程序注释记录，并为浏览页提供 live interpretation API。
- `expression`
  - 对单个 `h5ad` 执行坐标检测、注释列检查、program cache 准备和缓存读取。
- `gwas`
  - 返回疾病页使用的 program 级数据合同和来源说明。

## 运行提示

- 运行前先安装并激活 `gpd_web`。
- 推荐命令：
  - `conda activate gpd_web`
  - `bash web_design/scripts/run_backend.sh`
- 默认是稳定的非 `reload` 模式，避免本地文件监控导致服务启动失败。
- 只有在明确需要开发态热重载时才建议：
  - `GPD_WEB_RELOAD=1 bash web_design/scripts/run_backend.sh`
- 站点静态页面已挂载到同一个 FastAPI 服务上；启动后可直接打开：
  - `http://127.0.0.1:8000/expression.html`
- 需要重建站点参考数据时，先使用 `bash web_design/scripts/with_project_cache.sh <command>` 包装导出脚本。
