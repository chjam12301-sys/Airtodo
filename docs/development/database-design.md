# Airtodo：数据库与存储设计

状态：现行（体验版 schema v1）+ 目标（生产）｜更新：2026-12-19

## 1. 目标与权威边界

体验版使用浏览器 `localStorage`，键名为 `airtodo.experience.v1`。原因是数据量小、无账号、无查询服务，并且可以在静态托管上重复试用。

- 当前权威数据源：当前浏览器本地的单一 JSON 快照。
- 适用环境：Android Chrome / 桌面浏览器体验版。
- 容量边界：仅适合演示与轻量体验；不承诺跨浏览器、跨设备同步或大容量数据。
- 明确不解决：多人协作、并发写入合并、远程备份、真实账号数据隔离。这些属于生产数据库设计，不能把体验版结构直接当作生产 D1／SQLite schema。

## 2. 逻辑 schema v1

```json
{
  "schemaVersion": 1,
  "installId": "install_xxx",
  "tasks": [],
  "flashes": [],
  "projects": [],
  "calendarEvents": [],
  "focusSessions": [],
  "drafts": {},
  "preferences": {
    "nowView": "all",
    "captureType": "todo",
    "seedVersion": 1
  },
  "updatedAt": "ISO-8601"
}
```

实际对象字段的语义与约束见 [数据对象](./data-objects.md)；本文件只描述存储映射与持久化规则。

## 3. 键、集合与逻辑索引

| 集合 / 键 | 主键 | 常用查询 | 内存过滤或顺序 |
| --- | --- | --- | --- |
| tasks | id | 待办列表、按日期分组、项目归属、子任务、状态统计 | status；order；date；projectId；parentId |
| flashes | id | 未转待办的闪念列表 | convertedTaskId；createdAt DESC |
| projects | id | 项目列表、项目详情、动态建议 | lastActionAt；status |
| calendarEvents | id | 指定日期的日程 | date；kind |
| focusSessions | id | 运行中会话、历史、看板统计 | taskId；endedAt；startedAt |
| drafts | 固定路径（当前 `composer`） | 捕获输入草稿 | 直接读取键 |

体验版通过内存数组过滤实现查询，不存在物理索引。生产数据库必须为相同查询显式建立索引，并在数据对象变化时同步。

## 4. 写入、失败与一致性

### 4.1 正常写入

1. 页面事件调用领域动作（见 [接口契约](./api-contract.md)）。
2. 动作在 `mutate()` 的回调内校验/修改 `state`。
3. `mutate()` 先用 `JSON.stringify(state)` 保存回滚快照，再调用 `persist()` 写入 `localStorage`。
4. 写入成功后重渲染；任一步抛出错误时，恢复快照并提示失败，不把未保存结果当作成功。

### 4.2 存储失败的已知边界

- 存储对象修改或持久化失败：`mutate()` 回滚内存快照，界面保留当前输入（按钮/草稿仍由 `ui` 状态维持），并显示错误提示；详情字段重渲染后回到已保存值。
- 输入框草稿：输入时尝试写入 `state.drafts.composer`，失败时不打断输入；刷新后以最后一次成功写入为准。
- 首次启动 `persist()` 失败：进入 `storage.unavailable` 阻断态，不展示可写入的正常应用。
- 体验版没有跨标签页协调；多个标签页同时打开同一浏览器时后写覆盖先写，属于已知限制，生产实现需用版本号/冲突检测解决。

## 5. 加载、版本保护与迁移

`loadState()` 与实际存储保护逻辑：

| 读取结果 | 行为 | 是否写入 |
| --- | --- | --- |
| `localStorage` 无该键 | 标记 `fresh`，生成 seed v1 演示数据，首次持久化后进入应用 | 是（仅首次成功） |
| JSON 合法且 `schemaVersion === 1` | 补齐 `drafts`、`preferences` 缺省字段后正常加载 | 否（不在启动时无条件重写） |
| `schemaVersion > 1` | 进入 `storageGuard.blocked / reason=newer`；保留原始 raw 文本，页面显示「数据版本较新」；提供重新加载、导出原始 JSON、显式确认重置 | 否，直到用户显式确认重置 |
| `schemaVersion` 为其他非 1 值、缺失或非整数 | 进入 `blocked / unsupported` 或 `corrupt`；保留原始文本，允许导出或显式确认重置 | 否 |
| JSON 解析失败、顶层不是对象 | 进入 `blocked / corrupt`；保留原始文本，不覆盖 | 否 |
| `localStorage.getItem` 抛错 | 进入 `blocked / unavailable`；显示无法访问本机存储，不提供破坏性重置 | 否 |

迁移规则（v1 之后的实现要求）：

- 只有新增 schema v2 时再编写 `migrateV1ToV2` 等迁移函数；迁移前保留旧快照副本，迁移必须可重复执行且不改变对象 ID。
- 未知高版本或损坏数据不得被旧客户端静默用种子数据覆盖；必须保留原数据、阻断写入并提示不兼容。
- 每次 schema 变更必须添加旧版本样例、正常迁移和防覆盖测试。

## 6. 重置、删除与备份

- **恢复演示数据**：抽屉内用户确认后，用 `seedState()` 替换 `state` 并持久化；覆盖当前体验内容。
- **清空本机体验数据**：用户确认后清空 `tasks`、`flashes`、`projects`、`focusSessions`、`drafts`，`calendarEvents` 仅保留 seed 中 `kind=holiday` 的只读条目，再持久化。
- **不兼容数据重置**：仅在阻断态中由用户再次确认「重置为 v1 演示数据」后执行；执行前可导出 `raw` 原始 JSON 文件 `airtodo-experience-backup.json`。
- **浏览器清理站点数据**：由浏览器直接删除 `localStorage`，应用无法阻止或恢复；这是数据不在云端的直接后果。
- 不自动备份、不自动上传、不设置云同步。

## 7. 生产目标映射（未实现）

正式实现应在独立设计中把 `Task`、`Flash`、`Project`、`FocusSession` 等映射到本地数据库与云端存储，引入 `spaceId`、`revision`、`commandId`、`tombstone`、同步游标、服务端鉴权和冲突合并。体验版 v1 快照不能直接作为生产 DDL 或 D1 schema。

## 8. 验证清单

- [x] schema 与实际 `seedState()`、`loadState()`、`persist()` 一致。
- [x] 正常写入、刷新读取、存储失败回滚已测。
- [x] 未知高版本、损坏 JSON、存储不可用均不覆盖原数据（由保护分支测试验证）。
- [x] 重置需要用户明确确认；不兼容状态可先导出原数据。
- [x] 日志、URL、缓存键不写用户正文或密钥。
- [ ] 多标签并发冲突处理（体验版未实现，列为已知限制）。
- [ ] 正式迁移函数与旧版本样例（schema v2 出现前不适用）。