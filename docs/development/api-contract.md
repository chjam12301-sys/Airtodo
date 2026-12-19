# 接口契约

状态：现行（体验版本地接口）｜更新：2026-12-19

## 1. 当前边界

体验版没有远程 API。UI 只能通过统一动作层修改状态，不允许在视图模板中直接改写集合并绕过持久化。

## 2. 本地动作契约

| 动作 | 输入 | 成功结果 | 失败要求 |
| --- | --- | --- | --- |
| quickCreate | type, content | 创建对应对象，保留当前页，返回目标 ID 与类型 | 空内容不创建，草稿保留 |
| confirmAI | draft, result | 按修正后的 result 创建对象 | 未确认不得写入 |
| completeTask | taskId | status=done，写 completedAt | 目标不存在时提示，不改其他对象 |
| undoComplete | taskId | status=todo，清 completedAt | 非 done 不执行 |
| convertFlash | flashId | 创建 Task，Flash 记录 convertedTaskId | 不重复转换 |
| startFocus | taskId | 创建运行中 FocusSession | 已有运行会话时先恢复 |
| endFocus | sessionId, reason | 写 endedAt / endReason | 已结束会话不重复写 |
| restoreTask | taskId, target | 回今日待办或退回 Flash | 保留来源，不复制正文到日志 |
| saveDraft | key, text | 更新 drafts[key] | 失败时界面草稿不销毁 |

## 3. quickCreate 类型映射

| type | 写入对象 | 额外规则 |
| --- | --- | --- |
| todo | Task | 默认创建日，source=quick |
| flash | Flash | 不生成 Task |
| event | CalendarEvent | 本地体验事件；不冒充已写系统日历 |
| project | Project | 默认 active，不自动创建下一条待办 |

## 4. AI Sheet 契约

`analyzeLocal(text)` 仅返回建议，不写数据库：

```json
{
  "type": "todo",
  "title": "去买菜",
  "date": "2026-12-20",
  "startTime": "15:00",
  "projectId": null,
  "explanation": "本地规则模拟，可修改"
}
```

`confirmAI(result)` 是唯一直接写入入口。主输入框已有内容时只显示快速提交按钮，不能把草稿自动带入 AI Sheet。

## 5. 未来远程 API 基线（目标，未实现）

| 方法 | 路径 | 说明 |
| --- | --- | --- |
| POST | /v1/commands | 提交幂等 commandId、baseRevision 与变更字段 |
| GET | /v1/sync?cursor=... | 拉取授权空间内的增量变更 |
| POST | /v1/ai/submissions | 持久化输入并返回 submissionId |
| GET | /v1/ai/submissions/{id} | 获取识别状态与候选结果 |

所有远程请求必须鉴权；正文不进 URL。服务端不得信任客户端提交的 spaceId、UID 或对象权限。

## 6. 错误语义

体验版面向用户显示可行动提示，例如「内容还没有保存，请检查浏览器存储权限」。不向用户展示堆栈，不在错误提示中包含完整正文。
