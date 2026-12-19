# 数据对象

状态：现行｜适用：网页体验版 schema v1｜更新：2026-12-19

## 1. 对象关系

```text
Project 1 ─── N Task
Project 1 ─── N Flash
Task    1 ─── N FocusSession
Task    1 ─── N Task（parentId，最多一层）
AppState 1 ─── N CalendarEvent / Draft / AIResult
```

Task 与 Flash 是不同对象；转换时创建目标对象并保留来源关系，不同时把同一对象标成两种容器。Project 是归属与生命周期实体，不是第三个容器。

## 2. Task

| 字段 | 类型 | 必填 | 默认 | 约束 |
| --- | --- | --- | --- | --- |
| id | string | 是 | 生成 | 空间内稳定唯一 |
| content | string | 是 | — | trim 后非空，不强制改写 |
| date | YYYY-MM-DD | 是 | 创建日 | 日历日期，不含时间 |
| startTime | HH:mm / null | 否 | null | 有值才可形成时间轴排程 |
| durationMin | number / null | 否 | null | 正整数 |
| urgency | must / should / optional / null | 否 | null | 紧要性，不驱动自动完成 |
| status | todo / done / swallowed | 是 | todo | 无 doing；Focus 是会话 |
| projectId | string / null | 否 | null | 引用现有 Project |
| parentId | string / null | 否 | null | 仅允许一层子任务 |
| source | quick / ai / flash / focus / suggestion | 是 | quick | 记录创建路径 |
| createdAt / updatedAt | ISO 8601 | 是 | 当前 | UTC 时间戳 |
| completedAt | ISO 8601 / null | 否 | null | done 时写入 |
| order | number | 是 | 递增 | 全部视图手动排序兜底 |
| swallowedAt | ISO 8601 / null | 否 | null | 进入怪兽肚子时写入 |

## 3. Flash

| 字段 | 类型 | 约束 |
| --- | --- | --- |
| id / content / createdAt | string | 内容与时间必填 |
| projectId | string / null | 可空归属，不改变容器 |
| source | quick / ai / system / returned | 记录来源 |
| convertedTaskId | string / null | 转待办后保留追溯 |

## 4. Project

| 字段 | 类型 | 约束 |
| --- | --- | --- |
| id / name | string | 名称非空 |
| status | active / paused / done | 默认 active |
| goal | string / null | 一句话目标 |
| nextActionTaskId | string / null | 可空 |
| createdAt / lastActionAt | ISO 8601 | 最近动作时间用于建议 |

## 5. CalendarEvent

| 字段 | 类型 | 约束 |
| --- | --- | --- |
| id / title / date | string | 标题与日期必填 |
| startTime / endTime | HH:mm / null | 全天事件可为空 |
| kind | system / holiday / taskMirror / focus | 决定样式与只读性 |
| readOnly | boolean | system / holiday 恒为 true |
| taskId | string / null | 仅 Airtodo 关联对象可空 |

节假日等自动内容是独立只读最小对象，不生成 Task、Flash 或 Project。

## 6. FocusSession

| 字段 | 类型 | 约束 |
| --- | --- | --- |
| id / taskId | string | 关联同一待办 |
| startedAt | ISO 8601 | 会话开始时间 |
| endedAt | ISO 8601 / null | 运行中为 null |
| endReason | done / stuck / exit / null | 结束时写入 |
| projectSnapshotId | string / null | 保留历史项目归属 |

## 7. Draft 与 AIResult

- Draft：按 composer / aiSheet / detail:{id} 分区保存文本与更新时间。
- AIResult：本地模拟的建议类型、标题、日期、时间、项目；只有用户确认后才生成正式对象。

## 8. 核心不变量

1. 用户快速创建时选择的类型不可被后台逻辑改判。
2. AIResult 未确认前不产生 Task / Flash / Project / CalendarEvent。
3. 完成圈只改变 Task；Focus 运行不改变 Task 为“执行中”。
4. 节假日与系统事件只读，不进入 Airtodo 对象统计。
5. 子任务不能再拥有子任务；父任务完成联动在体验版中由用户逐条确认，不自动级联。
