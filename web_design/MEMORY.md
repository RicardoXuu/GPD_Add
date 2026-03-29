# GPD Web Design Memory

本文件只记录 `web_design/` 子项目的稳定风格与长期合同。

## 网站风格

- 把 `web_design/` 视为可单独迁移的网站工程，而不是 Fig6 浏览器的一个附属输出目录。
- 保持四页结构稳定：首页、展示页、表达页、疾病页。
- 术语固定：`展示页 = GPD program search and display page`，`表达页 = uploaded matrix program expression page`，`疾病页 = GWAS-based disease association page`。
- 所有页面共享同一导航、同一术语、同一主题变量和同一排版语言。
- 页面默认保持简洁、模块化、信息压缩，不允许用长段文案替代清晰的结构。
- 表达查看页优先采用 `画布 + 控件 + 简短摘要` 的结构，不做冗长分析报告页。
- 疾病页优先采用 `trait/program browse + detail panel` 的结构，不堆砌花哨图形；如果真实表未接入，必须直接显示缺失的数据合同，而不是用假数据冒充成品。
- 上传表达矩阵和大文件计算的状态必须清晰，上传数据、缓存和导出路径都要有明确定义。
- 表达页的真实上传合同固定为 `inspect -> prepare -> program view`，且 prepare 只应对同一数据集执行一次，之后所有 program 切换都应走缓存读取。

## 工程风格

- 网站开发目录统一包含 `docs/`、`site/`、`backend/`、`data/`、`scripts/` 和 `archive/`。
- 新数据合同必须先写文档，再写前后端代码。
- 优先使用轻量、直白、便于 Linux 服务器维护的实现。
- 如果某个页面或接口尚未接入真实数据，文档必须明确写出已接入范围、数据来源和剩余边界。
