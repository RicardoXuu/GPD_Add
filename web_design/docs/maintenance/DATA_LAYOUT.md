# Web Design Data Layout

## 目录

- `data/reference/browser/`
- `data/reference/gwas/`
- `data/reference/expression/raw/`
- `data/reference/expression/processed/`
- `data/uploads/`
- `data/derived/expression_runs/`
- `data/derived/gwas_views/`
- `data/cache/`
- `data/exports/`

## 使用规则

- 参考数据只读。
- 上传目录不允许和参考数据混写。
- 计算结果必须写入 `derived/`。
- 页面导出必须写入 `exports/`。
- 运行缓存与中间对象写入 `cache/`。

## 兼容性要求

- 所有路径默认以 `web_design/` 为根。
- Linux 服务器部署时，不依赖本机绝对路径。
