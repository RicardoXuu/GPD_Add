# Expression Test Datasets

本文件定义表达页上传流程的标准测试数据集。目标不是提供尽可能多的数据，而是提供一组可重复下载、可重复标准化、并且满足站点上传合同的数据样本。

## Upload Contract

标准测试数据集必须满足以下条件：

- 人类数据
- 观测数不超过 `10,000`
- 提供 `h5ad` 文件，或能稳定转换成 `h5ad`
- 包含表达矩阵
- 包含至少一种二维坐标：
  - `adata.obsm["X_umap"]`
  - 或 `adata.obsm["spatial"]`
- 包含明确的分类注释，可标准化到 `adata.obs["annotation"]`

## Selected Datasets

### 1. Human PBMC longitudinal cohort subset

- GEO accession: `GSM6416058`
- Source: https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSM6416058
- Citation: https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE210065
- Raw input: `web_design/data/reference/expression/raw/GSM6416058_RNA_PBMC.h5ad`
- Upload-ready output: `web_design/data/reference/expression/processed/GSM6416058_RNA_PBMC_demo.h5ad`
- Coordinates: `X_umap`
- Annotation source: source `obs["cell_type"]` copied to `obs["annotation"]`
- Notes:
  - 上传版为 `9000` 细胞的分层子集
  - `adata.X` 保留源 counts 矩阵
  - 细胞类型标签为语义化类别，适合作为表达页分组摘要的测试输入

### 2. Human GBM infiltrating T-cell sample MGH105

- GEO accession: `GSM6190775`
- Source: https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSM6190775
- Citation: https://pmc.ncbi.nlm.nih.gov/articles/PMC8675181/
- Raw input: `web_design/data/reference/expression/raw/GSM6190775_MGH105.h5ad`
- Upload-ready output: `web_design/data/reference/expression/processed/gbm_mgh105_gsm6190775_upload_ready.h5ad`
- Coordinates: `X_umap`
- Annotation source: `obs["Cell type granular"]`
- Notes:
  - 文件自带 `raw`
  - 注释粒度偏向 T-cell state，但仍属于明确的语义化类别

### 3. Classic Visium DLPFC slice 151673

- Primary source: https://research.libd.org/spatialLIBD/
- Raw ready-made input: `web_design/data/reference/expression/raw/DLPFC_151673.h5ad`
- Upload-ready output: `web_design/data/reference/expression/processed/visium_dlpfc_151673_upload_ready.h5ad`
- Coordinates: `spatial`
- Annotation source: `obs["truth"]`
- Supporting references:
  - https://www.nature.com/articles/s41593-020-00787-0
  - https://github.com/LieberInstitute/HumanPilot/blob/master/get_barcode_lists.R
- Notes:
  - 该样本是经典 Visium DLPFC 切片
  - 上传版将 `truth` 层级标签标准化为 `annotation`
  - 无标签 spot 会在准备阶段剔除，以保证分类注释明确

## Screened Out

以下候选文件已经检查过，但未纳入标准测试集：

- `pbmc3k_final.h5ad`
  - 只有 `leiden` 聚类，没有明确 cell-type label
- `GSM5289504_HRO_sc_Control2.h5ad`
  - `Celltype` 字段为数值编码 `0-5`，缺少站点可直接使用的语义标签映射

## Preparation Workflow

下载脚本：

- `web_design/scripts/fetch_expression_test_datasets.sh`

标准化脚本：

- `web_design/scripts/prepare_expression_test_datasets.py`

标准化脚本会：

- 保留原始下载文件于 `raw/`
- 生成上传版 `h5ad` 到 `processed/`
- 将选定注释列复制为 `obs["annotation"]`
- 验证坐标字段是否满足站点合同
- 写出处理清单 `web_design/data/reference/expression/processed/test_dataset_manifest.json`

## Usage

```bash
conda activate gpd_web
bash web_design/scripts/fetch_expression_test_datasets.sh
python web_design/scripts/prepare_expression_test_datasets.py
```
