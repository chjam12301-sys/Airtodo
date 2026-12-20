# Airtodo 开发入口

状态：现行｜主要平台：Android PWA（体验版）｜更新：2026-12-19

## 1. 产品与本轮边界

Airtodo 是面向 ADHD 用户的 AI 外脑，优先降低记录与开始做事的阻力。

当前体验版是独立、无构建步骤的静态 PWA，位于 `web-experience/`。它覆盖五个一级 Tab、双路径捕获、待办详情、Focus、重新规划、项目、日历、看板、侧边栏与怪兽肚子。

明确边界：

- 体验数据只保存在当前浏览器 `localStorage`，不跨设备同步。
- AI 辅助录入使用本地规则模拟，不调用真实模型。
- 系统日历、附件、通知、真实账号与云同步均未接入。
- `app/` 下是早期 Flutter 原型，不在本次体验版构建与发布链路内；生产目标架构另见架构文档，不代表已经实现。

## 2. 快速开始

```bash
cd /Users/sunnycao/Airtodo/web-experience
python3 -m http.server 4173
```

浏览器打开 `http://localhost:4173`。不要直接双击 `index.html` 验证离线能力，Service Worker 需要 HTTP(S)。

需要重置本地体验状态时，在应用侧边栏选择「恢复演示数据」或「清空本机体验数据」。

## 3. 检查、测试与发布

本机静态检查：

```bash
node web-experience/scripts/check.mjs
```

检查内容：HTML 内联脚本语法、`sw.js` 语法、manifest 必填字段和图标资源存在性。

端到端回归：

```bash
cd e2e
npm ci
npm test
```

### 迭代收尾自动化

每次迭代完成后的检查、发布、线上验证与私有工作区同步由脚本统一处理，用户不需要在 prompt 中重复这些步骤：

```bash
bash scripts/iteration-closeout.sh --all --message "<本次变更摘要>"
```

- `--release`：只收尾公开仓库（检查 → 提交允许目录 → 推送 → 按需等待 Pages 发布 → 校验线上 URL 与线上冒烟回归）。
- `--workspace`：只提交并推送私有工作区。
- `--all`：公开仓库与私有工作区一起收尾。
- 仅修改开发文档时脚本会自动跳过静态检查与本地 e2e；`--skip-tests` 仍可手动强制跳过。
- 线上默认跑冒烟回归；需要发布级完整线上回归时加 `--full-online`，完全跳过线上 e2e 可加 `--skip-online-e2e`。
- 规则与提交范围见根目录 `AGENTS.md`。

完整交互验证按 [测试与验收](./testing-strategy.md) 执行；最近一次使用 Playwright + Chrome/Chromium 在 Android 视口验证核心路径、离线重载和数据保护分支。

发布方式：推送到 `main` 且 `web-experience/**` 或工作流文件变化时，GitHub Actions 自动发布到 GitHub Pages。配置见 [发布与回滚](./deployment.md)。

## 4. 目录与入口

```text
/Users/sunnycao/Airtodo
├── web-experience/
│   ├── index.html              # 页面、样式、交互与本地数据逻辑
│   ├── manifest.webmanifest    # PWA 安装信息
│   ├── sw.js                   # 静态资源离线缓存
│   ├── assets/                 # 图标
│   └── scripts/check.mjs       # 本机结构检查脚本
├── docs/development/           # 本文档体系
├── e2e/                        # Playwright 核心回归与数据保护测试
├── .github/workflows/experience-pages.yml
└── app/                        # 早期 Flutter 原型，不在体验版链路内
```

## 5. 当前事实

| 项目 | 当前实现 | 目标或限制 |
| --- | --- | --- |
| 运行平台 | 静态 PWA，原生 HTML/CSS/JS | 后续生产端为 Flutter / 原生外壳 |
| 数据权威 | 当前浏览器 `localStorage`，键 `airtodo.experience.v1` | 生产目标为本地 SQLite + 授权云端账本 |
| 数据保护 | 遇到高版本、损坏数据或存储不可用时停止写入并提示 | 不静默覆盖；需用户显式确认重置 |
| 外部服务 | 无真实账号、云同步、系统日历与模型调用 | AI、日历与同步均为后续独立阶段 |
| 当前版本 | 0.1.2 · schema v1 | |
| 发布地址 | `https://chjam12301-sys.github.io/Airtodo/` | GitHub Pages + HTTPS |
| 测试证据 | `scripts/check.mjs` + Playwright 移动视口验证 | 真实 Android 系统行为仍需人工确认 |

## 6. 开发文档地图

| 文档 | 回答的问题 | 维护时机 |
| --- | --- | --- |
| [架构与数据边界](./architecture.md) | 模块如何分层、数据在哪里、第三方与安全边界是什么 | 技术栈、模块、外部依赖或数据流变化 |
| [数据对象](./data-objects.md) | 有哪些业务对象、字段语义、生命周期和不变量 | 对象或业务语义变化 |
| [数据库设计](./database-design.md) | 本地存储如何读写、防覆盖、迁移、失败恢复与重置 | schema、存储实现或持久化规则变化 |
| [接口契约](./api-contract.md) | 本地动作如何写入数据，远程 API 的目标边界 | 动作或接口变化 |
| [核心流程与状态](./ui-states.md) | 核心用户路径、异常状态、反馈与恢复 | 页面、交互或空态变化 |
| [测试与验收](./testing-strategy.md) | 如何证明主流程、兼容性、数据保护和发布可用 | 风险、测试范围变化 |
| [发布与回滚](./deployment.md) | 如何发布、更新缓存、验证与回退 | 托管或发布链路变化 |
| [ADR 0001](./adr/0001-static-pwa-for-experience.md) | 为什么体验版采用独立静态 PWA | 决策被替换时新增 ADR，不改历史 |

PRD 与设计稿是上游：`docs/产品需求文档｜ADHD 外脑.md` 定义产品意图；Ardot `https://ardot.tencent.com/file/758275024643409` 定义当前界面。

## 7. 协作与变更

1. 产品意图变化顺序：PRD / Ardot → 开发契约 → 实现 → 测试 → 发布 → 记录结果。
2. 一次提交处理一个可验证主题；提交使用 `docs:`、`feat:`、`fix:`、`test:`、`ci:`、`chore:` 前缀。
3. 对象或 schema 变化必须同步数据对象、数据库设计、迁移与测试；页面变化同步流程状态和测试；接口变化同步错误语义；发布链路变化同步发布文档。
4. 「现行」只能描述已实现且可验证的事实；目标能力标注为目标，不得写成已上线。
5. 发现 PRD、设计与实现冲突时先标记，再以最新用户明确决策为准统一修订，不在代码中私自选一种解释。
6. 不要提交密钥、本机数据库、用户内容、`__pycache__` 或构建垃圾。

## 8. 云电脑与手机协作

云电脑工作目录固定为：

- 公开仓库：`/home/user/Airtodo`（`web-experience/` + `docs/development/`，推送后自动发布 Pages）。
- 私有工作区：`/home/user/Airtodo-workspace`（产品 PRD、方案、计划与源码快照）。
- 同步入口：`bash /home/user/airtodo-sync.sh`（拉取两个仓库并报告版本）。

Mac 本地修改产品资料后，通过 `/Users/sunnycao/Airtodo-workspace/sync-from-mac.sh` 推送到私有工作区；云电脑任务开始前先执行同步入口。手机端在豆包 App「工作任务」模式选择云电脑，用固定指令说明两个目录先读 `docs/development/README.md` 与 `product-development-sop`。

完整链路、手机端固定指令与常见问题见 [云电脑与手机协作](./cloud-workflow.md)。

## 9. 当前待办与续作入口

- 真实 Android 真机人工确认：软键盘、触摸手感、系统返回、安装到主屏幕、字体放大。
- 体验版已知限制见测试结论文档；真实 AI、云同步、系统日历权限属于后续生产阶段，不在本轮体验版内假装实现。
- 当前版本 schema 为 v1，尚无正式迁移函数；新增 v2 前先按数据库设计的迁移与防覆盖规则补齐实现和测试。