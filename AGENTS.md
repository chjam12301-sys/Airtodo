# Airtodo Agent 默认工作流

每次迭代结束后的检查、发布与同步，不需要用户再写进 prompt，默认按本文件执行。

## 开始前

- 云电脑项目入口 Skill：`airtodo-project`（自动触发，负责同步与固定目录）
- 用户只需描述任务；不要要求用户补充项目路径、同步命令或收尾步骤
- 云电脑先执行：`bash /home/user/airtodo-sync.sh`
- 阅读：`docs/development/README.md`、`docs/development/testing-strategy.md`
- 产品资料位于私有工作区：`/home/user/Airtodo-workspace`（Mac 为 `/Users/sunnycao/Airtodo-workspace`）
- 公开仓库只提交：`web-experience/`、`docs/development/`、`e2e/`、`scripts/`、`AGENTS.md`、`.github/workflows/`

## 迭代收尾（默认自动执行）

完成修改后运行：

```bash
bash scripts/iteration-closeout.sh --all --message "<本次变更摘要>"
```

脚本按顺序执行：

1. 静态检查 `node web-experience/scripts/check.mjs`
2. 本地完整端到端回归 `e2e/`（核心交互、离线缓存、数据保护）
3. 仅提交公开仓库允许目录，推送 `main`
4. 若变更包含 `web-experience/` 或工作流文件：等待 GitHub Actions 发布，校验线上 URL，并默认运行线上冒烟回归；发布级验证可加 `--full-online` 运行完整线上回归
5. 若私有工作区有变更：提交并推送私有仓库

只修改开发文档或产品资料时，脚本会自动跳过静态检查与本地 e2e，无需手动加 `--skip-tests`。

只同步产品资料/私有工作区时使用：

```bash
bash scripts/iteration-closeout.sh --workspace --message "<说明>"
```

## Mac 本地自动同步

Mac 上由 launchd 用户代理 `com.sunnycao.airtodo-sync` 常驻运行 `/Users/sunnycao/airtodo-watch.js`：

- 监听 `/Users/sunnycao/Airtodo` 的文件变化（忽略 `.git`、`node_modules`、构建缓存等）；本地改动静默 90 秒后触发 `/Users/sunnycao/airtodo-mac-sync.sh`，不是固定高频轮询。
- 每 15 分钟仅做一次远端拉取与补同步，用于接收云电脑推送。
- 公开仓库发现 `web-experience/`、`docs/development/`、`e2e/`、`scripts/`、`AGENTS.md`、`.github/workflows/` 变更且静默 60 秒后，自动调用 `scripts/iteration-closeout.sh --release` 完成检查、提交、推送、按需等待发布与线上冒烟验证。
- 私有工作区先拉取云电脑内容，将较新的产品资料回写到 Mac 本地，再通过 `sync-from-mac.sh` 提交推送。
- 日志：`~/Library/Logs/airtodo-mac-sync.log`。
- 手动立即触发：`launchctl kickstart -k gui/$(id -u)/com.sunnycao.airtodo-sync`，或直接运行 `bash /Users/sunnycao/airtodo-mac-sync.sh`。

## 约束

- 测试失败不得跳过或伪造通过，先修复再交付。
- 不要用脚本提交与本次迭代无关的文件。
- 发布后必须确认线上 URL 可访问；无法确认时明确说明。
- 用户只需描述本次任务，无需重复“检查、推送、发布、验证、同步”步骤。