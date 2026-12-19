# Airtodo：接口契约（体验版本地动作）

状态：现行｜范围：静态 PWA 体验版｜更新：2026-12-19

## 1. 调用边界

体验版没有远程 API。页面不直接拼接持久化 JSON，而是在事件处理中调用下列本地动作；写操作统一经 `mutate()` 提交到 `localStorage` 路径 `airtodo.experience.v1`。

本契约描述**用户可观察的动作语义**；函数名对应当前 `web-experience/index.html` 实现，不承诺生产版的内部命名。

## 2. 本地动作

| 动作 / 函数 | 输入 | 成功结果 | 失败或约束 |
| --- | --- | --- | --- |
| `createByType(type, content, source, options)` | type: todo / flash / event / project；content；source；可选 date/startTime/projectId/parentId | 创建对应对象并返回 `{id,type,route}` | 空内容或未知类型抛错；不能把 AI 建议类型自动当快速路径类型 |
| `quickSave()` | `ui.composerText` + `state.preferences.captureType` | 按当前类型创建对象；清空输入与 `drafts.composer`；显示「已创建 · 查看」 | 空文本不创建；失败回滚且不关闭输入状态 |
| `analyzeLocal()` | `ui.aiText` | 生成 `ui.aiResult`（类型、标题、日期、时间、项目、解释）；不写入任何业务对象 | 空文本不生成；仅为本地规则模拟 |
| `confirmAI()` | AI Sheet 中的 `type`、`title`、`date`、`startTime`、`projectId` | 以 `source=ai` 创建对象；关闭 Sheet 并清空 AI 草稿；显示「已创建 · 查看」 | 标题为空不保存；未确认不生成对象 |
| `completeTask(taskId)` | 待办 ID | 在 `todo` 与 `done` 间切换；完成时写 `completedAt` 并显示撤销；撤销时清空 `completedAt` | 目标不存在直接忽略；不影响子任务级联 |
| `convertFlash(flashId, focus?)` | 闪念 ID；是否立即 Focus | 创建 `source=flash` 的 Task；原 Flash 写 `convertedTaskId`；可转到 Focus | 已转换的 Flash 不重复转换 |
| `startFocus(taskId)` | 待办 ID | 关闭其他未结束会话（endReason=exit），创建或恢复本待办的运行中 FocusSession，跳转 Focus 视图 | 待办不存在直接忽略 |
| `endFocus(sessionId, reason)` | 会话 ID；done / stuck / exit | 写入 `endedAt` 与 `endReason` | 已结束会话由调用方避免重复结束；结果写入本地快照 |
| `returnFlash(taskId)` | 待办 ID | 新建 `source=returned` 的 Flash，删除原 Task 及其子任务，跳到闪念 | 任务不存在不执行 |
| `deleteTask(taskId)` | 待办 ID | 用户确认后删除 Task 及其子任务；回到 NOW | 用户取消则不变 |
| `restoreTask(taskId)` | 怪兽肚子中的任务 ID | 状态改回 `todo`，日期改为今天，清空 `swallowedAt` | 无任务不执行 |
| `focus-done / focus-stuck / focus-exit` | FocusSession ID | 分别完成待办并结束会话、结束并进入重新规划、只结束会话返回 NOW | 会话不存在时界面回到无结果页 |
| `add-subtask(parentId)` / `replan-split(id)` | 父任务 ID + 文本 | 创建一层子任务 | 子任务不能再添加子任务；列表/详情按实现限制 |
| `apply-rewrite(id)` | 待办 ID | 将内容改写为可执行的小版本并返回详情 | 无任务不执行 |
| `reset-demo` / `clear-data` | 无 | 用户确认后恢复演示数据或清空体验数据 | 任何重置仅在用户确认后执行；不自动调用 |
| 阻断态 `reset-incompatible` | 无 | 用户确认后删除不兼容原始数据并恢复 seed v1 | 不可恢复；执行前提供导出原始 JSON |
| 阻断态 `export-raw` | 无 | 下载原始 localStorage 文本为 `airtodo-experience-backup.json` | 无原始文本时不显示按钮 |

## 3. 类型映射

| type | 写入对象 | 额外规则 |
| --- | --- | --- |
| todo | Task | 默认创建日，`source=quick` 或 `ai`，`status=todo` |
| flash | Flash | 不生成 Task |
| event | CalendarEvent | 本地体验事件，`kind=event`、`readOnly=false`；不冒充已写入系统日历 |
| project | Project | `status=active`，不自动创建下一条待办 |

## 4. AI Sheet 契约

`analyzeLocal(text)` 只返回建议，不写数据库。`confirmAI(result)` 是 AI 路径唯一写入入口。主输入框已有内容时只显示快速提交按钮，不能把主输入框草稿自动带入 AI Sheet。

本地规则模拟的输出字段：

```json
{
  "type": "todo",
  "title": "会议讨论体验",
  "date": "2026-12-20",
  "startTime": "15:00",
  "projectId": null,
  "explanation": "本地规则模拟"
}
```

## 5. 错误语义

- 空内容/空标题：不创建对象，保留用户输入并提示。
- `mutate()` 内存储失败：恢复修改前快照，显示「还没有保存，请检查浏览器存储权限」，不向用户展示堆栈或完整正文。
- 存储不兼容或不可用：不执行写入，进入阻断态页面（见 [数据库设计](./database-design.md)）。阻断态没有业务动作入口。
- 所有错误提示都不把用户正文拼进 URL、控制台错误或远端日志。

## 6. 未来远程接口边界

当前不定义、不模拟任何远程 API。未来进入生产阶段时，若要加入账号、云同步或云端 AI 识别，应另行新增接口契约文档，明确鉴权、幂等、权限、数据保留和错误语义；在此之前不把生产目标写成已在体验版实现。