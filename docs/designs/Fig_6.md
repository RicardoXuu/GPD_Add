# Figure 6 Design Spec

## 1. Figure mission

Figure 6 不是单纯再加一张结果图，而是把 `gene program dictionary` 的资源价值做成读者可以直接上手的入口。

它必须证明：

1. program 与 module 结果已经被整理为可查询资源，而不是论文内部中间产物。
2. 用户可以从 `gene`、`cell type`、`program ID` 三个最自然的入口快速找到相关 programs。
3. program 详情、module 详情与组织覆盖信息可以在一个统一界面里被清楚浏览。

## 2. Why Fig 6 is needed

当前稿件已经有多张主图展示方法学和生物学案例，但“资源稿是否真的可用”仍然缺少一个直观交付层。

固定判断如下：

- 如果 GPD 被定义为 dictionary，就需要一个 dictionary-style entry point。
- 只给静态 heatmap、network、bubble panel，不足以支撑“资源可被查询和复用”的主张。
- Fig 6 最适合承担 “resource delivery + usage example” 角色，并与独立静态原型一起交付。

## 3. Existing baseline

- `src/Add_26/Fig_6/` 当前只有占位文件，没有正式脚本。
- `figures/Add_26/Fig_6/`、`data/Add_26/Fig_6/`、`reports/Add_26/Fig_6/` 在本轮之前没有正式输出。
- 因此 Fig 6 没有历史渲染结果可审，本轮属于从空白基线建立首个可运行原型。

## 4. Chosen figure structure

### Panel A

- 主题：GPD resource scope overview
- 形式：4 个高信息量 summary cards 或紧凑统计 panel
- 必须展示：
  - total programs
  - total modules
  - searchable genes
  - covered datasets / tissues

### Panel B

- 主题：interactive browser main interface
- 形式：浏览器 UI 截图或矢量界面 mockup
- 必须展示：
  - 左侧 query 区
  - 中部 result list
  - 右侧 program detail / module detail

### Panel C

- 主题：gene-to-program query example
- 形式：界面局部截图或排版后的查询结果示例
- 必须展示：
  - 输入单基因后命中的相关 programs
  - program 的代表性 annotation / hub genes
  - 代表性 modules

### Panel D

- 主题：cell-type-to-program query example
- 形式：界面局部截图或排版后的筛选结果示例
- 必须展示：
  - 输入 cell type 后的 program 聚合结果
  - 对应 broad lineage / category
  - 组织或 dataset 覆盖痕迹

## 5. Panel-level redesign targets

### 5.1 Panel A resource scope

- 当前问题：
  - 稿件缺少一个资源规模总览
- 最终目标：
  - 读者在 3 秒内知道数据库包含多少 program、module、gene 和 dataset
- 设计判断：
  - 不做装饰性 infographic
  - 用简洁数字卡片加短说明

### 5.2 Panel B browser interface

- 当前问题：
  - 没有任何可视入口说明读者如何使用数据库
- 最终目标：
  - 截图本身就能说明资源如何被浏览
- 设计判断：
  - 三栏结构固定：query、results、detail
  - 主配色克制、正文可截图

### 5.3 Panel C gene query

- 当前问题：
  - program 与 gene 的关系目前只存在于原始表和网络图
- 最终目标：
  - 读者能看到 gene query 如何返回相关 programs 与 representative modules
- 设计判断：
  - 优先使用单基因示例
  - 结果按 program relevance 排序

### 5.4 Panel D cell-type query

- 当前问题：
  - 当前主图没有一个面向资源使用者的“按 cell type 找 program”入口
- 最终目标：
  - 把 GPD 的注释价值转成一个直观查询动作
- 设计判断：
  - 同时匹配 broad cell class 与 annotation text
  - program detail 中显示 module count 与 tissue footprint

## 6. Code landing plan

建议新增代码落在 `src/Add_26/Fig_6/`：

- `F6_01_build_resource_browser.py`
  - 从 program / module / gene 原始表构建浏览器所需数据层
  - 输出 canonical TSV、JSON 和前端 `data.js` bundle
- `browser/index.html`
  - 独立可打开的 UI 原型入口
- `browser/app.css`
  - UI 草稿样式
- `browser/app.js`
  - 查询、筛选、结果渲染与详情联动逻辑

判断：

- 数据构建阶段使用 Python 更适合大表整理与 JSON 打包。
- 前端阶段不引入框架，保持单文件静态原型，降低交付复杂度。

## 7. Expected source tables

- `data/Add_26/Fig_6/fig6_program_catalog.tsv`
- `data/Add_26/Fig_6/fig6_module_catalog.tsv`
- `data/Add_26/Fig_6/fig6_gene_program_index.tsv`
- `data/Add_26/Fig_6/fig6_celltype_summary.tsv`
- `data/Add_26/Fig_6/fig6_browser_payload.json`

## 8. Expected outputs

- `reports/Add_26/Fig_6/ui_draft/index.html`
- `reports/Add_26/Fig_6/ui_draft/app.css`
- `reports/Add_26/Fig_6/ui_draft/app.js`
- `reports/Add_26/Fig_6/ui_draft/data.js`
- `reports/Add_26/Fig_6/fig6_data_summary.md`

## 9. Visual grammar

- 背景采用浅色纸面风格，不走默认白底紫色路线。
- 标题使用更有层级感的 serif，正文使用清晰 sans。
- 颜色分工固定：
  - 结构色：teal
  - 强调色：rust
  - 中性底色：paper / sand / slate
- 模块表格和统计卡片保持低噪声、强对齐、少图例。

## 10. Validation checklist

- 是否可以直接按 `gene` 查询到相关 programs
- 是否可以直接按 `cell type` 过滤出相关 programs
- program detail 是否同时显示 annotation、hub genes、module count、tissue footprint
- module list 是否可作为独立数据库浏览，而不是 program 附属备注
- UI 是否可以直接截图作为 Fig 6 草稿，而不是仅供调试

## 11. Priority and difficulty

- 优先级：`High`
- 设计难度：`Medium-High`
- 建议工期：`2 to 4 days`
