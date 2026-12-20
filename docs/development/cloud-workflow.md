# Airtodo：云电脑与手机协作

状态：现行｜范围：Mac + 豆包办公云电脑 + 手机端｜更新：2026-12-20

## 1. 同步链路

```text
Mac 本地 /Users/sunnycao/Airtodo
  ├─ 公开仓库 chjam12301-sys/Airtodo ──→ GitHub Pages（线上体验版）
  │     web-experience/ + docs/development/ + e2e/
  └─ 私有仓库 chjam12301-sys/Airtodo-workspace
        产品文档、方案、计划、app/backend 源码快照
                    │
                    ▼
云电脑 /home/user/Airtodo
      /home/user/Airtodo-workspace
                    │
                    ▼
手机端豆包 App → 工作任务 → 云电脑
```

公开仓库与私有仓库都以 GitHub 为单一事实源；云电脑开始任务前先拉取，避免拿旧上下文工作。

## 2. Mac 端操作

公开代码与开发文档（`web-experience/`、`docs/development/`、`e2e/`）修改后，在 `/Users/sunnycao/Airtodo` 正常提交并推送：

```bash
cd /Users/sunnycao/Airtodo
git add <变更文件>
git commit -m "<说明>"
git push origin main
```

产品 PRD、方案、计划、`dev/`、`app/`、`backend/` 修改后，同步到私有工作区：

```bash
bash /Users/sunnycao/Airtodo-workspace/sync-from-mac.sh
```

Mac 两个仓库均已配置 SSH 443 专用部署密钥，以及本地同步/发布脚本。

### Mac 自动同步

Mac 上通过 launchd 用户代理 `com.sunnycao.airtodo-sync` 常驻运行 `/Users/sunnycao/airtodo-watch.js`：

- 文件事件驱动：监听 `/Users/sunnycao/Airtodo` 的有效文件变化，本地改动静默 90 秒后触发 `/Users/sunnycao/airtodo-mac-sync.sh`。
- 每 15 分钟仅做一次远端拉取与补同步，用于接收云电脑推送。
- 公开目录有静默 60 秒后的改动时，自动调用 `scripts/iteration-closeout.sh --release` 完成检查、提交、推送、按需等待 Pages 发布与线上冒烟验证。
- 私有工作区自动拉取远端更新并回写到 Mac 本地产品资料目录，再通过 `sync-from-mac.sh` 提交推送。
- 查看日志：`tail -f ~/Library/Logs/airtodo-mac-sync.log`。
- 手动立即触发：`launchctl kickstart -k gui/$(id -u)/com.sunnycao.airtodo-sync`。
- 临时关闭：`launchctl bootout gui/$(id -u) ~/Library/LaunchAgents/com.sunnycao.airtodo-sync.plist`。

## 3. 云电脑端操作

每次任务开始先执行：

```bash
bash /home/user/airtodo-sync.sh
```

脚本会拉取公开仓库和私有工作区，输出当前提交、Node/npm/Chromium 版本。

验证命令：

```bash
cd /home/user/Airtodo
node web-experience/scripts/check.mjs
cd /home/user/Airtodo/e2e
npm test
```

线上冒烟回归（日常收尾默认）：

```bash
cd /home/user/Airtodo/e2e
npm run test:smoke
```

线上完整回归（发布级验证）：

```bash
cd /home/user/Airtodo/e2e
npm run test:online
```

默认迭代收尾命令（无需用户重复说明）：

```bash
bash /home/user/Airtodo/scripts/iteration-closeout.sh --all --message "<本次变更摘要>"
```

仓库根目录 `AGENTS.md` 已把该脚本约定为默认收尾流程：静态检查、本地完整 e2e（仅文档变更自动跳过）、公开仓库提交推送、按需等待 GitHub Actions 发布与线上 URL / 冒烟回归、私有工作区同步都会自动执行；需要线上完整回归时加 `--full-online`。

## 4. 手机端操作

在豆包 App 打开「工作任务」模式，选择「云电脑」并选中 Airtodo 项目后，直接发送任务即可，像聊天一样，例如：

```text
把 NOW 页的待办卡片再精简约一点，完成后同步更新 PRD 和线上体验版。
```

不需要再附带项目路径、同步命令、检查、发布或私有仓库同步步骤。

云电脑已配置用户级 Skill `airtodo-project`：当任务属于 Airtodo，或包含 NOW、待办、闪念、日历、看板、捕获坞、AI 输入框、Speed Dial、PRD、设计稿对齐、体验版等关键词时，助手会自动加载该 Skill，执行同步、进入项目目录、读取 `AGENTS.md` 与 `product-development-sop`，并按默认收尾流程处理。

如果任务描述比较泛，带上「Airtodo」三个字可提高命中稳定性。初次创建的 Skill 在新对话中生效；已有旧对话如未识别，可新开云电脑任务或说一句「处理 Airtodo 项目」切入。

## 5. 常见问题

- 云电脑拉取失败：确认能访问 `ssh.github.com:443`，并检查 `/home/user/.ssh/airtodo_public`、`/home/user/.ssh/airtodo_private` 是否存在且权限为 600。
- 公开仓库改动没有上线：检查提交是否推送成功，以及变更是否包含 `web-experience/**` 或工作流文件；仅有 `docs/development/` 或 `e2e/` 变更不会触发 Pages 发布。
- 测试失败：先运行 `bash scripts/iteration-closeout.sh --check` 定位是本地构建还是线上版本；不要跳过失败测试直接推送。
- 手机端看不到文件：确认选择的是「云电脑」而不是「本地电脑」，并要求助手按固定指令先执行同步脚本。