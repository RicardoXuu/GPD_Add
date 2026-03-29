# Web Design Data Root

本目录是多页面网站专用数据根目录。

- `reference/`
  - 网站静态参考数据，本地生成；大体积导出文件保留在本地工作区
  - `reference/expression/raw/` 保存原始参考数据下载文件
  - `reference/expression/processed/` 保存上传版标准化 `h5ad`
- `uploads/`
  - 用户上传原始文件，本地运行时目录
- `derived/`
  - 计算产物，本地运行时目录
- `cache/`
  - 中间缓存，本地运行时目录
- `exports/`
  - 导出结果，本地运行时目录
