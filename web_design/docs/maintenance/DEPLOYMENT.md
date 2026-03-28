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

## 当前状态

- 前端为可浏览 scaffold。
- 后端为 contract-first scaffold。
- 生产部署前需要补齐：
  - h5ad 真实读取与 program score 计算
  - GWAS 数据加载
  - 上传目录清理策略
