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

- `Scaffold`
- `Preview`
- `Partial`
- `Ready`

站点当前尚未进入 `Ready`。
