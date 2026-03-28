# GPD Website Backend

本目录是多页面网站的 Python 后端骨架。

## 当前阶段

- 已定义接口路径和数据返回形态。
- 已拆出 `browser`、`expression`、`gwas` 三个服务入口。
- 真实的 `h5ad` 读取、program score 计算和 GWAS 数据加载将在后续迭代中接入。

## 计划中的主要接口

- `GET /health`
- `GET /api/site/manifest`
- `GET /api/browser/program/{program_id}`
- `POST /api/expression/inspect`
- `POST /api/expression/score`
- `GET /api/gwas/program/{program_id}`

## 运行提示

当前代码主要用于固定目录和接口合同。正式运行前需要先安装 `requirements.txt` 中的依赖。
