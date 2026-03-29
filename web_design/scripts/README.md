# Web Design Scripts

本目录用于保存网站工程的打包、导出和维护脚本。

- `package_site.sh`
  - 打包当前网站工程。
- `with_project_cache.sh`
  - 为项目命令设置 `NUMBA_CACHE_DIR` 和 `MPLCONFIGDIR`。
- `run_backend.sh`
  - 在当前已激活环境中，以项目级缓存变量启动网站后端。
- `export_browser_reference.py`
  - 从现有 Fig6 浏览器数据库导出 `web_design/` 自己使用的 GPD 浏览参考数据。
- `export_disease_reference.py`
  - 导出疾病页使用的 Fig5-derived 站点数据。
- `prepare_labeled_pbmc_expression_demo.py`
  - 处理标准 PBMC 示例数据并生成表达页所需的 inspect 与 score 输入。
- `export_expression_demo.py`
  - 导出表达页 bundled sample 的站点数据资产。
