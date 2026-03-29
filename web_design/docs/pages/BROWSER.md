# GPD Display Page Specification

## 页面职责

- 承接现有 Fig6 浏览器的核心价值。
- 支持 program、gene、context 三类入口。
- 为选中的 program 提供跨页面跳转：
  - 查看 expression
  - 查看 disease

## 保留元素

- 程序检索
- 程序摘要
- 代表性 gene / tissue / module
- 程序注释

## 新增要求

- 顶栏导航与全站一致。
- 页面标题区与首页、Expression、GWAS 页保持相同结构。
- 选中 program 后，右侧或标题区提供统一的 deep links。
- 页面使用 `web_design/data/reference/browser/` 导出的真实 GPD 参考数据。
- live annotation 的主后端实现位于 `web_design/backend/app/services/annotation.py`，主注释记录写入 `web_design/data/reference/browser/annotations/`。
- 静态前端直接读取 `site/assets/data/browser/` 中的导出资产。
- 详情区当前展示：
  - 程序摘要
  - stored annotation 摘要
  - 代表性 genes
  - tissue coverage
  - representative modules

## 非目标

- 不在本页处理上传数据。
- 不在本页展示完整 GWAS 结果。
