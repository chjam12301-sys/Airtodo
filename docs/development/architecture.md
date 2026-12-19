# 架构说明

状态：现行｜所有者：产品与技术共同维护｜更新：2026-12-19

## 1. 体验版架构

采用独立静态 PWA，不改动 `app/` 下现有 Flutter 工程。运行位置为 `web-experience/`。

```text
Android Chrome / 桌面浏览器
          │
          ▼
index.html（语义结构 + 响应式 CSS + 原生 JavaScript）
          ├── 视图层：五个 Tab、详情、Sheet、Focus、抽屉
          ├── 状态层：单一 appState + render 调度
          ├── 领域动作：create / complete / convert / restore / focus
          └── Repository：localStorage schema v1
                       │
                       └── 浏览器本机持久化

manifest.webmanifest + sw.js：安装外壳与静态资源离线缓存
```

## 2. 设计决策

- 原生 JavaScript，无框架、无构建步骤，降低免费托管与后续迭代成本。
- 所有主要对象写入同一个带版本号的本地快照，写动作统一经 Repository，避免页面各自维护不一致数据。
- 使用 hash 路由表达详情等二级页面；五个一级 Tab 保留在同一应用壳内。
- 所有外部服务默认缺席；没有网络时，除首次获取静态文件外，核心交互仍可运行。
- AI Sheet 用明确的本地规则生成建议，结果可编辑并由用户确认；不调用真实模型，不宣称真实 AI 已完成。

## 3. 体验版与生产边界

| 能力 | 体验版 | 生产目标 |
| --- | --- | --- |
| 数据权威 | 当前浏览器 localStorage | 本地数据库 + 授权云端账本 |
| 身份 | 无 | Firebase Authentication |
| 同步 | 无 | Cloudflare Workers / D1 / 变更日志 |
| AI | 本地规则模拟 | 服务端队列、结构化识别与确认 |
| 日历 | 演示系统事件 + 本地对象 | 系统日历授权、只读外部事件与镜像 |
| 平台 | Android Chrome / 响应式 Web | iOS、Android、macOS 原生外壳 |

## 4. 关键工程约束

1. 不把体验版 localStorage 结构直接当作生产 D1 schema。
2. 不在客户端保存密钥，不把任务正文写入 URL、远端日志或分析事件。
3. 页面切换不丢失当前对象 ID；草稿与已保存对象分开。
4. 所有写操作先更新本地状态，再渲染和持久化；失败时保留界面输入并提示。
5. 缓存升级必须带版本号，Service Worker 不长期劫持旧 HTML。

## 5. 模块约定

当前为单文件体验原型，逻辑按注释分为常量与工具、种子数据、持久化、路由、视图、动作、Sheet、Focus、初始化。若代码继续增长，按 `domain / data / ui / platform` 拆分，不先引入框架。
