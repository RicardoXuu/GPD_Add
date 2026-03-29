# GPD Website Architecture

## 1. 目标

本网站的目标是把当前单页 `GPD` 浏览器扩展为一套多页面资源入口，使用户能够：

1. 在首页快速理解项目与功能入口。
2. 在 GPD 浏览页查询 program、gene、cell type 或 tissue，并阅读程序注释。
3. 在表达查看页上传单个 `h5ad` 数据集，计算 program expression，并在 `spatial` 或 `X_umap` 坐标上交互展示。
4. 在 GWAS 页浏览程序与疾病或 trait 的关联结构。

## 2. 总体信息架构

### 2.1 页面

- `Home`
  - 项目摘要、功能入口、跨页面动线说明。
- `GPD Browser`
  - 程序查询、注释阅读和跨页面跳转入口。
- `Expression Viewer`
  - 上传单个 AnnData 数据集，计算 program score，展示二维表达分布。
- `GWAS Viewer`
  - 查看 program 与 trait 或 disease 的关联性。

### 2.2 跨页面跳转原则

- 从 `Browser` 页选中某个 program 后，可以跳到：
  - `Expression Viewer`，预填 `program`
  - `GWAS Viewer`，预填 `program`
- 从 `Gene` 搜索得到的 program 结果，也必须保留上述跳转能力。
- 首页只承担分流，不承担深度分析逻辑。

### 2.3 共享交互组件

- 顶栏导航
- 页面标题区
- 上下文 ribbon
- 标签或状态 pill
- 详情折叠区
- 跨页面 action 按钮

## 3. 风格原则

- 简洁、自然、现代化，但不追求炫技。
- 配色使用克制的冷暖中性色，加单一蓝绿色强调色。
- 每页都应优先把最重要的一个交互区域放在首屏。
- 文字说明必须压缩，只保留用户做判断所需的信息。

## 4. 外部参考吸收原则

### 4.1 Expression Viewer

参考 `cellxgene` 的优点：

- 主画布优先
- 表达图为核心
- 控件不遮挡画布
- gene / feature 选择逻辑明确

本项目不直接复制其复杂生态，而是只保留：

- 单文件上传
- 单个 program 选择
- 二维表达分布
- 按 annotation 分组的简洁 summary

### 4.2 GWAS Viewer

参考 `sc2GWAS` 的优点：

- trait/program 浏览为主
- 详情在旁边展开
- 查询逻辑比说明文字重要

本项目不复制其复杂数据库门户，只保留：

- program 到 trait 的主关联视图
- trait 过滤与 disease summary
- 程序层面的解释入口

## 5. 目录合同

- `site/`
  - 静态页面、共享 CSS、共享 JS。
- `backend/`
  - Python API 与数据加载逻辑。
- `data/`
  - 参考数据、上传数据、派生结果、缓存、导出。
- `docs/`
  - 架构、页面、维护和数据合同。
- `archive/`
  - 冻结保存的旧版网页与数据库。

## 6. 实现快照

- 目录结构、共享导航、共享术语和跨页面 deep link 已固定。
- 展示页使用真实 GPD 导出资产。
- 表达页使用标准 PBMC 示例数据和后端 score 接口。
- 疾病页使用 Fig5-derived 站点资产，并保留 program 到 trait 的浏览动线。
