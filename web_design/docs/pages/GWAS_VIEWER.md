# GWAS Viewer Page Specification

## 页面职责

- 展示 program 与 trait 或 disease 的关联性。
- 允许按 trait、system 或 disease group 筛选。
- 为 program 提供回跳到 Display 和 Expression 的链接。

## 首屏结构

- 左侧检索与筛选
- 中央 program-trait 视图
- 右侧 selected program / trait 详情

## 数据要求

- 使用 `data/Add_26/Fig_5/fig5_enrichment_long.tsv` 和 `fig5_trait_metadata.tsv` 作为主数据来源。
- 页面侧重浏览和解释，不重复 Fig5 的全部统计过程。
- 当前页面已接入真实 Fig5 导出数据，并按 program 聚合为轻量站点资产。

## 非目标

- 不做复杂的多页数据库门户。
- 不做过度花哨的 bubble forest 或长表堆叠。
