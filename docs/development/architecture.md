# Airtodo：架构与数据边界

状态：现行｜适用：Android PWA 体验版｜更新：2026-12-19

## 1. 系统上下文

```text
Android Chrome / 桌面浏览器
          │
          ▼
web-experience/index.html
  ├── 页面渲染：render() 生成语义 HTML，经 esc() 转义动态文本后写入 #app
  ├── 交互事件：点击 / 输入 / 变更 / hashchange 委托
  ├── 领域动作：createByType、quickSave、confirmAI、completeTask、convertFlash、start/endFocus 等
  ├── 状态容器：单一 state 快照 + transient ui 状态
  └── 持久化：persist() / loadState() → localStorage「airtodo.experience.v1」
          │
          ├── manifest.webmanifest + sw.js → 安装外壳与静态离线缓存
          └── 无远程服务、无第三方脚本、无账号系统
```

## 2. 模块与代码组织

当前为单文件、无构建步骤、原生 JavaScript 应用，代码按注释分区组织，不宣称存在独立 Repository 模块。

| 逻辑模块 | 实际位置 / 函数 | 职责 |
| --- | --- | --- |
| 工具与图标 | `esc`、`pad`、`localDate`、`icon` | 转义、日期格式化、内联 SVG 图标 |
| 存储与守卫 | `storageGuard`、`loadState`、`persist`、`mutate` | 读取、写入、兼容性拦截、失败回滚 |
| 路由 | `route`、`go`、`back` | hash 路由与返回 |
| 通用视图 | `topbar`、`taskCard`、`bottomNav`、`captureDock` | 顶部栏、待办卡、底部导航与捕获组件 |
| 一级页面 | `nowView`、`flashView`、`projectsView`、`calendarView`、`boardView` | 五个一级视图 |
| 二级视图 | `taskDetail`、`projectDetail`、`monsterView`、`replanView`、`focusView` | 详情、项目、怪兽肚子、重新规划、Focus |
| 覆盖层 | `sheetView`、`drawerView`、`toastView` | AI Sheet、Focus 选择 Sheet、侧边抽屉、轻提示 |
| 领域动作 | `createByType`、`quickSave`、`analyzeLocal`、`confirmAI`、`completeTask`、`endFocus` 等 | 业务写入与会话流转 |
| 初始化 | `seedState`、`render`、Service Worker 注册 | 首次演示数据、渲染入口、离线缓存 |

若要继续拆分，优先按「领域动作 / 持久化 / 视图 / 平台」保持边界，不先引入框架。

## 3. 权威数据源与数据流

- 当前权威数据源是当前浏览器 `localStorage` 的单一 JSON 快照，不是远程数据库。
- 写入路径：事件 → 动作函数 → 校验或组装对象 → `mutate()` 内修改 `state` → `persist()` 序列化写入 → 重渲染。
- `mutate()` 在修改前保存 `state` 快照；任一步失败会恢复该快照并提示「还没有保存，请检查浏览器存储权限」，不把未持久化结果展示为保存成功。
- 读取路径：启动时 `loadState()` 读取并校验 `schemaVersion`，结果分三种：
  1. 无数据：首次启动进入 `fresh`，使用演示数据并在成功后写入。
  2. `schemaVersion === 1`：正常加载，补齐缺省字段。
  3. 未知版本、损坏 JSON 或格式非法：设置 `storageGuard.blocked`，保留原始文本，不调用 `persist()`，页面显示只读保护提示；仅当用户显式确认重置才覆盖。
- 浏览器拒绝访问 `localStorage` 时进入 `unavailable` 阻断态，不提供破坏性重置。
- 草稿单独保存在 `state.drafts.composer`；AI Sheet 文本与识别结果在 `ui` 内存状态中，不写入持久化对象，未经确认不会创建业务对象。
- Service Worker 只缓存本站静态资源与页面导航，不缓存远程业务数据。

## 4. 当前与生产目标边界

| 能力 | 当前实现 | 生产目标 / 后续方向 |
| --- | --- | --- |
| 数据权威 | 浏览器 localStorage 单一快照 | 本地数据库 + 授权云端账本 |
| 身份 | 无账号、无登录 | 真实身份与空间授权 |
| 同步 | 无 | 增量变更与冲突处理 |
| AI | `analyzeLocal()` 本地规则模拟 | 服务端队列、结构化识别与确认 |
| 日历 | 演示系统事件、节假日与本地事件；只读样式区分 | 系统日历授权、只读外部事件与镜像 |
| 平台 | 响应式 Web / Android Chrome PWA | iOS、Android、macOS 原生外壳 |
| 发布 | GitHub Pages 静态托管 | 视生产架构另行决策 |

## 5. 数据与安全边界

以下为体验版现行约束，不是生产系统的完整安全方案：

- 用户正文只存于当前浏览器 `localStorage`；不上传 GitHub、Actions 日志、Pages 服务、分析服务或模型供应商。
- 页面渲染通过 `innerHTML` 组装模板，所有用户可控文本都经 `esc()` 转义；对象 ID 与枚举值由内部生成或校验。不是“完全禁用 innerHTML”，也不应把未转义的动态内容加入模板。
- 不把任务正文写入 URL hash（路由只带对象 ID）、控制台日志或错误报告。
- 不嵌入 API 密钥、账号令牌或私有配置；不加载第三方脚本、追踪像素或远程字体。
- AI Sheet 明确显示本地规则模拟；附件、系统日历按钮只展示体验提示，不读取真实设备数据。
- 历史高版本、损坏数据与存储不可用均不得被旧版本静默覆盖；保护提示中提供重新加载、在可用时导出原始 JSON，以及仅在可恢复场景下由用户确认重置。
- 清理浏览器站点数据、换浏览器或换设备会丢失体验数据，应用侧边栏明确说明并只允许用户主动触发重置。

未来接入真实账号、云同步、系统日历、附件或云端 AI 时，必须新增数据流、第三方接收方、保留期限、删除与导出、密钥管理和访问控制的专项评审，不能直接沿用体验版边界。

## 6. 工程约束与验证

1. 不把体验版 `localStorage` schema 直接当作生产数据库 schema。
2. 写操作经 `mutate()`；存储不可用或数据不兼容时不得写入。
3. 页面切换保留对象 ID；草稿与已保存对象分开。
4. Service Worker 缓存名随版本更新（当前 `airtodo-experience-v0.1.1`），升级后删除旧缓存。
5. 运行 `node web-experience/scripts/check.mjs` 检查脚本语法、manifest 与图标资源。
6. 数据保护分支与核心交互由 [测试与验收](./testing-strategy.md) 的用例验证；真机行为需单独人工确认。