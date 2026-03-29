# GPD Web Design Agent Principles

本文件是 `web_design/` 子项目的本地治理合同。

当任务主要涉及多页面网站、前端交互、网站后端、部署目录、上传表达矩阵流程或 GWAS 网站展示时，应在读取仓库根目录 `AGENT.md` 后继续读取本文件。

## 读取顺序

1. 仓库根目录 [AGENT.md](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/AGENT.md)
2. 仓库根目录 [MEMORY.md](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/MEMORY.md)
3. [web_design/MEMORY.md](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/web_design/MEMORY.md)
4. [web_design/docs/SITE_ARCHITECTURE.md](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/web_design/docs/SITE_ARCHITECTURE.md)
5. [web_design/docs/BACKEND_ARCHITECTURE.md](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/web_design/docs/BACKEND_ARCHITECTURE.md)
6. 对应页面或维护文档

## 核心边界

- `web_design/` 是网站工程目录，不应把新的页面壳或接口代码继续塞回 `src/Add_26/Fig_6/`。
- 网站层允许采用更清晰的前后端目录分工，但仍应避免无必要的大型框架或难以接手的工程化复杂度。
- 前端统一维护共享导航、共享术语、共享颜色和共享布局节奏，不允许每个页面自说自话。
- 后端优先服务三类能力：
  - GPD 程序查询和跨页面跳转
  - 单个 `h5ad` 上传后的程序表达打分与可视化
  - 程序和 GWAS trait 的关联浏览
- 对表达页，默认工程原则是“上传一次、准备一次、缓存读取多次”；任何会重新引入重复读取 `h5ad` 的方案都应先被视为高风险设计。
- 任何会影响页面含义或交互动线的改动，必须先更新 `web_design/docs/` 再改代码。

## 交互设计规则

- 所有页面必须保持同一顶栏导航、同一术语和同一动作命名。
- 同一概念只允许一个主名称，例如 `Program`、`Gene`、`Trait`、`Expression viewer`。
- 页面长度要受控。默认优先单屏关键视图 + 折叠信息，而不是长篇说明。
- 模块默认职责要清晰，避免重复说明同一信息。
- 允许使用参考示例数据，但必须在文档和界面上明确写出数据来源、覆盖范围和适用边界。

## 工程规则

- 网站相关数据目录、缓存目录、上传目录和导出目录统一放在 `web_design/data/`。
- 新的部署或打包脚本统一放在 `web_design/scripts/`。
- 如果网站层需要引用旧 Fig6 结果，应通过冻结快照或显式导出资产实现，不直接依赖未导出的局部工作文件。
- 如果更新了任何 `web_design/` 下的正式文件，同一轮必须更新仓库根目录 [docs/AI_CHANGELOG.md](/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot/docs/AI_CHANGELOG.md)。
