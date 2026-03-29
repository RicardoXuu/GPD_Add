# Expression Reference Datasets

本文件定义表达页额外参考数据集的原始下载布局、标准化目标和维护约束。它们与标准测试集分开管理，用于扩展脑、肺腺癌和肾脏场景下的页面验证与演示。

## Target Layout

- `web_design/data/reference/expression/raw/brain/`
- `web_design/data/reference/expression/raw/lung_adenocarcinoma/`
- `web_design/data/reference/expression/raw/kidney/`
- `web_design/data/reference/expression/processed/brain/`
- `web_design/data/reference/expression/processed/lung_adenocarcinoma/`
- `web_design/data/reference/expression/processed/kidney/`

## Selected Sources

### Human brain

- Source accession: `GSE243292`
- File target: `GSE243292_ADsnRNAseq_GEO.h5ad`
- Source URL: https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE243292
- Upload-ready output: `processed/brain/brain_gse243292_upload_ready.h5ad`
- Annotation source: `obs["final_celltype"]`
- Coordinate handling:
  - Source object does not ship `X_umap`
  - Preparation computes `X_umap`
- Notes:
  - `var["genename"]` is promoted to `var_names`
  - 上传版保持人类基因符号，便于和 GPD 直接匹配

### Human lung adenocarcinoma

- Source file: `Bischoff_2021_lung_cancer_patient_data_processed_tcells.h5`
- Source URL: https://figshare.com/articles/dataset/Processed_and_extracted_T_cell_scRNA-seq_lung_adenocarcinoma_datasets/25977025
- Upload-ready output: `processed/lung_adenocarcinoma/luad_bischoff_tcells_upload_ready.h5ad`
- Annotation source: `obs["celltype_1"]`
- Coordinate handling:
  - Source object already ships `obsm["X_umap"]`
- Rationale:
  - 人类肺腺癌来源 T-cell 子集
  - 明确提供语义化 subtype 注释
  - `layers["counts"]` 可直接作为上传版表达矩阵

### Human kidney

- Source accession: `GSM7474780` with `GSE234788` metadata
- Source URL:
  - https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSM7474780
  - https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE234788
- Raw targets:
  - `GSM7474780_S2.rna..h5ad`
  - `GSE234788_GEO_RNA_446267cells_meta.csv.gz`
- Upload-ready output: `processed/kidney/kidney_gsm7474780_shareseq_upload_ready.h5ad`
- Annotation source: `GSE234788_GEO_RNA_446267cells_meta.csv.gz -> celltype`
- Coordinate handling:
  - Source object does not ship `X_umap`
  - Preparation computes `X_umap`
- Notes:
  - 系列级 metadata 通过规范化 barcode 与样本 `obs_names` 连接
  - 上传版只保留能与系列级 metadata 对上的 RNA 细胞
  - `renal_region` 会保留为辅助分类字段

## Workflow

下载脚本：

- `web_design/scripts/fetch_expression_reference_datasets.sh`

标准化脚本：

- `web_design/scripts/prepare_expression_reference_datasets.py`

标准化脚本必须完成以下任务：

- 检查表达矩阵来源
- 检查并标准化坐标到 `spatial` 或 `X_umap`
- 选定明确语义的 `annotation` 列
- 在缺失二维坐标时计算 `X_umap`
- 生成上传版 `h5ad`
- 写出处理清单 `reference_dataset_manifest.json`

当前脚本行为：

- 默认复用已经生成的上传版结果
- 只有传入 `--force` 时才重新执行标准化
- `--dataset all` 会读取现有上传版并写出总清单

## Standardized Outputs

- `processed/brain/brain_gse243292_upload_ready.h5ad`
  - `122606` observations
  - `26423` genes
  - `X_umap`
  - `7` annotation levels
- `processed/lung_adenocarcinoma/luad_bischoff_tcells_upload_ready.h5ad`
  - `41637` observations
  - `25797` genes
  - `X_umap`
  - `6` annotation levels
- `processed/kidney/kidney_gsm7474780_shareseq_upload_ready.h5ad`
  - `39631` observations
  - `58050` genes
  - `X_umap`
  - `29` annotation levels

总清单位置：

- `processed/reference_dataset_manifest.json`

## Notes

- 原始文件保留在 `raw/`
- 上传版文件写入 `processed/`
- 若某个原始来源缺失坐标，标准化步骤可以计算 `X_umap`
- 若某个原始来源缺失清晰的语义注释，必须在清单中标记并终止生成上传版
- `raw/` 中可以保留辅助候选文件，但上传版只由脚本声明的主参考源生成
