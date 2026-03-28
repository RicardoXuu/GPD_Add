# GPD Website Backend

本目录是多页面网站的 Python 后端骨架。

## 推荐环境

- 网站后端和 expression 计算默认使用 `web_design/env/gpd_web.yml`
- 安装脚本：
  - `bash web_design/env/install_gpd_web.sh`
- 激活后运行：
  - `conda activate gpd_web`
  - `uvicorn web_design.backend.app.main:app --reload --host 127.0.0.1 --port 8000`

## 当前阶段

- 已定义接口路径和数据返回形态。
- 已拆出 `browser`、`expression`、`gwas` 三个服务入口。
- `expression` 已可对单个 `h5ad` 做真实 inspect 与 program score；`browser` 和 `gwas` 也已有对应读取入口。

## 计划中的主要接口

- `GET /health`
- `GET /api/health`
- `GET /api/site/manifest`
- `GET /api/browser/program/{program_id}`
- `POST /api/expression/inspect`
- `POST /api/expression/score`
- `GET /api/gwas/program/{program_id}`

## 运行提示

当前代码主要用于固定目录和接口合同。正式运行前需要先安装 `gpd_web` 环境或 `requirements.txt` 中的依赖。
