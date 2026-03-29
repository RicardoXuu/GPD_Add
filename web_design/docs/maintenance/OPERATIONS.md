# Web Design Operations

## 1. 冻结旧版本

- 每次大改版前，先把当前稳定网页保存到 `archive/`。
- 冻结内容至少包括：
  - 前端源码
  - 关键数据库
  - 离线交付包
  - 对应设计文档

## 2. 更新流程

1. 更新 `docs/` 合同
2. 修改 `site/` 或 `backend/`
3. 如有必要，更新 `data/` 的 manifest 或说明
4. 更新仓库根目录 `docs/AI_CHANGELOG.md`

## 3. 页面一致性检查

- 顶栏导航是否一致
- 页面标题区是否一致
- 共享术语是否一致
- 跨页面 deep link 是否可理解
- 同一按钮是否复用同一视觉语法

## 4. 状态标记

- 站点变更记录统一写入仓库根目录 `docs/AI_CHANGELOG.md`。
- 需要长期保留的网页快照写入 `archive/`，并配套保存对应的说明文档。

## 5. Expression 上传操作规则

- 真实用户上传流程按 `inspect -> prepare -> program view` 执行。
- 对同一个 `upload_id`，prepare 阶段默认只准备一次；如需重算，应显式触发 `Refresh cache`。
- 不在批量 program 切换或页面刷新时重新扫描整个 `h5ad`。
- 对运行失败的数据集，保留 inspect 结果和错误信息，便于复查，不直接删除现场。
- 对空匹配 program 返回稳定 `empty_match`，不允许因单个 program 失败而使整个数据集失效。
