# Airtodo：数据对象

状态：现行｜适用：体验版 schema v1｜更新：2026-12-19

## 1. 对象关系与边界

```text
Project 1 ─── N Task
Project 1 ─── N Flash
Task    1 ─── N FocusSession
Task    1 ─── N Task（parentId，仅一层子任务）
AppState 1 ─── N CalendarEvent / Draft
```

- `Task` 与 `Flash` 是不同对象。闪念转待办时创建新 `Task`，原 `Flash` 记录 `convertedTaskId`，不把同一对象当成两个容器。
- `Project` 是归属与生命周期实体，不是第三个采集容器。
- `CalendarEvent` 只保存系统只读事件、节假日与本地日程事件。日历视图中的待办条目与 Focus 记录是从 `Task`、`FocusSession` 派生的展示项，不另存为 `CalendarEvent`。
- `AIResult` 是 `ui.aiResult` 中的临时识别结果，不是持久化对象；用户确认前不会产生业务对象。

## 2. Task

| 字段 | 类型 | 必填 | 默认 | 业务约束 |
| --- | --- | --- | --- | --- |
| id | string | 是 | 系统生成 | 空间内稳定唯一，不复用 |
| content | string | 是 | — | trim 后非空，不强制改写用户原话 |
| date | YYYY-MM-DD | 是 | 创建日 | 日历日期，不含时间 |
| startTime | HH:mm / null | 否 | null | 有值才形成时间轴排程 |
| durationMin | number / null | 否 | null | 当前体验版只保留字段，不参与计算 |
| urgency | must / should / optional / null | 否 | null | 紧要性，不驱动自动完成 |
| status | todo / done / swallowed | 是 | todo | 没有 doing；Focus 是会话对象 |
| projectId | string / null | 否 | null | 引用现有 Project |
| parentId | string / null | 否 | null | 只允许一层子任务 |
| source | quick / ai / flash / focus / suggestion | 是 | quick | 记录创建路径 |
| createdAt / updatedAt | ISO 8601 | 是 | 当前 | UTC 时间戳 |
| completedAt | ISO 8601 / null | 否 | null | 完成时写入，撤销时清空 |
| order | number | 是 | 生成时递增 | 列表排序兜底 |
| swallowedAt | ISO 8601 / null | 否 | null | 当前 seed 中用于怪兽肚子示例，尚无自动收走规则 |

## 3. Flash

| 字段 | 类型 | 约束 |
| --- | --- | --- |
| id | string | 稳定唯一 |
| content | string | 非空文本 |
| projectId | string / null | 可空归属，不改变容器 |
| source | quick / ai / returned | 记录创建或退回来源 |
| createdAt | ISO 8601 | 创建时间 |
| convertedTaskId | string / null | 转待办后保留追溯；转过的闪念不再出现在闪念列表 |

## 4. Project

| 字段 | 类型 | 约束 |
| --- | --- | --- |
| id | string | 稳定唯一 |
| name | string | 名称非空 |
| status | active / paused / done | 默认 active |
| goal | string | 可为空字符串；为空时展示「还没有写目标」 |
| nextActionTaskId | string / null | 当前体验版保留字段，未实现自动维护 |
| createdAt / lastActionAt | ISO 8601 | 最近动作时间用于 NOW 动态建议卡判断 |

## 5. CalendarEvent

| 字段 | 类型 | 约束 |
| --- | --- | --- |
| id | string | 稳定唯一 |
| title / date | string | 标题与日期必填 |
| startTime / endTime | HH:mm / null | 全天事件可为空 |
| kind | system / holiday / event | system / holiday 来自演示系统日历，event 为用户本地创建日程 |
| readOnly | boolean | system / holiday 恒为 true，event 为 false |
| taskId | string / null | 预留关联；当前体验版存储事件均为 null |

节假日等自动内容是独立只读最小对象，不生成 `Task`、`Flash` 或 `Project`。日历视图中派生的待办条目使用视图内 `kind = task`，Focus 历史使用视图内 `kind = focus`，都不写回 `calendarEvents`。

## 6. FocusSession

| 字段 | 类型 | 约束 |
| --- | --- | --- |
| id | string | 稳定唯一 |
| taskId | string | 关联待办；待办删除后历史可能孤立，视图需容错 |
| startedAt | ISO 8601 | 会话开始时间 |
| endedAt | ISO 8601 / null | 运行中为 null |
| endReason | done / stuck / exit / null | 结束时写入；新开 Focus 时会先关闭未结束会话并记 exit |
| projectSnapshotId | string / null | 开始时的项目归属快照 |

## 7. Draft

- 当前只持久化 `drafts.composer`：主捕获输入框的文本草稿，输入时尝试写入，保留在未输入空串时的内存中。
- AI Sheet 的 `aiText` 与 `aiResult` 当前只存在于 `ui` 内存，不跨刷新保留；对象详情没有独立草稿。
- 目标中的多位置草稿（如 `aiSheet`、`detail:{id}`）尚未实现，不得按已存在使用。

## 8. 核心不变量

1. 用户快速创建时选择的类型不可被 AI 或后台逻辑改判。
2. `AIResult` 未确认前不产生 `Task`、`Flash`、`Project` 或 `CalendarEvent`。
3. 完成圈只改变 `Task.status` 与 `completedAt`；Focus 运行不把 Task 改为「执行中」。
4. 节假日与系统事件只读，不进入 Airtodo 对象统计；清除体验数据时只保留 kind=holiday 的 seed 条目。
5. 子任务不能再拥有子任务；完成父任务不自动级联子任务。
6. 持久化数据一旦发现为未知高版本、损坏或格式非法，旧客户端不得覆盖原数据。
7. 所有对象 ID 不复用；转换或退回时通过来源字段/关联字段保留可追溯关系。

## 9. 样例与追溯

正常样例（Task）：`{ "id":"task_x", "content":"给投资人发进展", "date":"2026-12-19", "status":"todo", "projectId":"project_y", "source":"quick" }`。

边界样例（Flash 转 Task）：原 Flash 保留 `convertedTaskId`，新 Task 的 `source=flash`，之后修改 Task 不回写 Flash 内容。

关联文档：[数据库设计](./database-design.md)、[接口契约](./api-contract.md)、[核心流程与状态](./ui-states.md)、[测试与验收](./testing-strategy.md)。