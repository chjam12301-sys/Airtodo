# 数据库设计

状态：现行（体验版）+ 目标（生产）｜更新：2026-12-19

## 1. 体验版存储选择

使用 `localStorage`，键名 `airtodo.experience.v1`。原因是数据量小、无账号、无需查询服务，且可在免费静态托管上提供可重复的试用体验。它不是生产数据库，也不承诺跨浏览器或跨设备同步。

## 2. 逻辑 schema v1

```json
{
  "schemaVersion": 1,
  "installId": "uuid",
  "tasks": [],
  "flashes": [],
  "projects": [],
  "calendarEvents": [],
  "focusSessions": [],
  "drafts": {},
  "preferences": {
    "selectedTab": "now",
    "nowView": "all",
    "captureType": "todo",
    "seedVersion": 1
  }
}
```

## 3. 键与逻辑索引

| 集合 | 主键 | 常用查询 | 逻辑索引 / 排序 |
| --- | --- | --- | --- |
| tasks | id | 按日期、状态、项目、父子 | date；status+order；projectId；parentId |
| flashes | id | 创建时间倒序 | createdAt DESC |
| projects | id | 状态与最近动作 | status；lastActionAt DESC |
| calendarEvents | id | 日期与类型 | date+kind |
| focusSessions | id | 待办与开始时间 | taskId+startedAt DESC |
| drafts | key | 编辑位置 | 以 key 直接读取 |

体验版通过内存过滤实现上述查询；生产数据库必须显式建立对应索引。

## 4. 事务与持久化

每个领域动作按以下顺序执行：

1. 读取当前快照并验证目标对象存在。
2. 在内存中完成一次原子变更。
3. 序列化并写入 `airtodo.experience.v1`。
4. 写成功后重渲染；异常时提示并保留用户输入。

localStorage 不具备多表事务，因此所有集合共享一个快照，避免跨键部分写入。写入失败不宣称保存成功。

## 5. 初始化、迁移与重置

- 首次启动写入 `schemaVersion=1` 和演示数据，`seedVersion` 防止重复注入。
- 后续读取先做字段填充与版本检查；未知高版本不覆盖原数据，提示版本不兼容。
- 迁移函数命名 `migrateV{n}ToV{n+1}`，必须可重复执行且不改变对象 ID。
- 「重置体验数据」只删除体验版键，再生成种子数据；不得影响其他域名或其他产品存储。

## 6. 保留、容量与隐私

- 体验版不自动上传、不设置云备份；清理浏览器站点数据会删除本机内容。
- 正文不写日志；导出功能若后续加入，必须由用户主动触发。
- 容量异常时提示导出或重置，不静默清空。

## 7. 生产目标映射

正式实现应在独立设计中把 Task、Flash、Project、Submission、ChangeSet、FocusSession 映射到本地 SQLite 与云 D1，并引入 spaceId、revision、commandId、tombstone 与同步游标。本文的 v1 快照不能直接作为 D1 DDL。

## 8. 变更检查清单

- [ ] 数据对象文档已同步。
- [ ] 迁移函数与旧版本样例已加入测试。
- [ ] 对象 ID 与来源关系保持稳定。
- [ ] 重置范围未扩大。
- [ ] 未在日志、URL 或缓存键中写入正文。
