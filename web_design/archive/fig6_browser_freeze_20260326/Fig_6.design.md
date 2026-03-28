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

- `src/Add_26/Fig_6/` 已经有首版资源浏览器原型和数据构建脚本，但检索规则仍偏宽松，用户面向的文案和部署结构也仍需整理。
- 当前正式浏览器数据层已迁移到 `data/Add_26/Fig_6/browser_db/`，浏览器打包产物已迁移到 `reports/Add_26/Fig_6/program_browser/` 与 `reports/Add_26/Fig_6/program_browser_bundle/`。
- 因此本轮不是从空白开始，而是在已有首版原型上完成严格检索、图示增强、注释接口和部署结构重构。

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
  - program 级 circular gene prominence 图示
  - program 级 tissue distribution 图示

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
  - 首版原型已有入口，但程序检索、基因检索和上下文检索规则仍不够严格
- 最终目标：
  - 截图本身就能说明资源如何被浏览，而且检索行为与用户预期一致
- 设计判断：
  - 三栏结构固定：query、results、detail
  - 主配色克制、正文可截图
  - program ID 搜索仅允许“缺失前导 0”的容错，不再允许任意 substring 匹配
  - gene 搜索结果必须是 exact match，但提供大小写无关的 prefix 建议
  - cell / tissue 搜索改为更严格的词级匹配，避免把弱相关 program 一起拉进结果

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
  - 同时支持 strict cell-type 和 tissue / organ 入口
  - program detail 中显示 module count、tissue footprint 和 AI annotation slot

### 5.5 Program detail expansion

- 当前问题：
  - 首版 detail 只展示文本标签和 module 表，缺少足够直观的 program-level summarization
- 最终目标：
  - 用户在右栏内即可快速判断 program 的主导基因结构、组织来源和注释状态
- 设计判断：
  - 加入 circular gene prominence 图示，使用程序内归一化频次为主权重
  - 加入 tissue distribution 横向条形图，直接展示 linked module 的组织构成
  - 预留 stored annotation 和 live annotation 两条独立信息链

## 6. Code landing plan

建议新增代码落在 `src/Add_26/Fig_6/`：

- `F6_01_build_resource_browser.py`
  - 从 program / module / gene 原始表构建浏览器所需数据层
  - 输出 `browser_db/catalog/`、`browser_db/payload/`、`browser_db/annotations/` 和前端 `data.js` bundle
- `f6_annotation_common.py`
  - 统一注释 prompt、provider catalog 和 API 请求适配逻辑
- `F6_02_generate_program_annotations.py`
  - 批量生成并持久化 stored annotations
- `F6_03_annotation_service.py`
  - 提供浏览器调用的本地 `/api/annotate` 服务
- `browser/index.html`
  - 独立可打开的 UI 原型入口
- `browser/app.css`
  - UI 草稿样式
- `browser/app.js`
  - 查询、筛选、结果渲染、图示绘制、annotation 交互和详情联动逻辑

判断：

- 数据构建阶段使用 Python 更适合大表整理与 JSON 打包。
- 前端阶段不引入框架，保持单文件静态原型，降低交付复杂度。

## 7. Expected source tables

- `data/Add_26/Fig_6/browser_db/catalog/program_catalog.tsv`
- `data/Add_26/Fig_6/browser_db/catalog/module_catalog.tsv`
- `data/Add_26/Fig_6/browser_db/catalog/gene_program_index.tsv`
- `data/Add_26/Fig_6/browser_db/catalog/celltype_summary.tsv`
- `data/Add_26/Fig_6/browser_db/catalog/program_gene_weights.tsv`
- `data/Add_26/Fig_6/browser_db/payload/browser_payload.json`
- `data/Add_26/Fig_6/browser_db/annotations/program_annotations.json`
- `data/Add_26/Fig_6/browser_db/annotations/annotation_targets_m0001_m0100.tsv`

## 8. Expected outputs

- `reports/Add_26/Fig_6/program_browser/index.html`
- `reports/Add_26/Fig_6/program_browser/app.css`
- `reports/Add_26/Fig_6/program_browser/app.js`
- `reports/Add_26/Fig_6/program_browser/assets/data.js`
- `reports/Add_26/Fig_6/program_browser_bundle/site/*`
- `reports/Add_26/Fig_6/program_browser_bundle/server/*`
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

- 是否可以直接按 canonical `program ID` 查询到单一目标 program，并且只容忍缺失前导 0
- 是否可以直接按 exact `gene` 查询到相关 programs，同时提供 prefix 建议而不误触发结果
- 是否可以直接按 strict `cell type / tissue` 查询到相关 programs
- program detail 是否同时显示 annotation、hub genes、module count、tissue footprint、gene prominence 和 tissue distribution
- module list 是否可作为独立数据库浏览，而不是 program 附属备注
- stored annotation 和 live annotation 接口是否都具备清晰入口
- UI 是否可以直接截图作为 Fig 6 草稿，而不是仅供调试

## 11. Priority and difficulty

- 优先级：`High`
- 设计难度：`Medium-High`
- 建议工期：`2 to 4 days`
