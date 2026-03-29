# Web Design Scripts

本目录用于保存网站工程的打包、导出和维护脚本。

- `package_site.sh`
  - 打包当前网站工程。
- `with_project_cache.sh`
  - 为项目命令设置 `NUMBA_CACHE_DIR` 和 `MPLCONFIGDIR`。
- `run_backend.sh`
  - 在当前已激活环境中，以项目级缓存变量启动网站后端。
- `generate_program_annotation.py`
  - 生成或刷新单个 program 的结构化注释记录，主输出写入 `web_design/data/reference/browser/annotations/program_annotations.json`。
- `run_annotation_service.py`
  - 直接启动 `web_design` 网站后端，并启用 `/api/annotate`。
- `export_browser_reference.py`
  - 从现有 Fig6 浏览器数据库导出 `web_design/` 自己使用的 GPD 浏览参考数据。
- `export_disease_reference.py`
  - 导出疾病页使用的 Fig5-derived 站点数据。
- `prepare_labeled_pbmc_expression_demo.py`
  - 处理标准 PBMC 示例数据并生成表达页所需的 inspect 与 score 输入。
- `export_expression_demo.py`
  - 导出表达页 bundled sample 的站点数据资产。
- `fetch_expression_test_datasets.sh`
  - 下载表达页上传流程使用的标准测试数据集原始文件。
- `prepare_expression_test_datasets.py`
  - 将标准测试数据集整理为上传页可直接接受的 `h5ad` 格式，并执行合同级校验。
- `fetch_expression_reference_datasets.sh`
  - 下载脑、肺腺癌和肾脏参考数据集的原始文件。
- `prepare_expression_reference_datasets.py`
  - 将脑、肺腺癌和肾脏参考数据集标准化为上传页可直接接受的 `h5ad` 格式，并写出处理清单。
