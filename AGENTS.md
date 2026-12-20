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
2. 本地端到端回归 `e2e/`（核心交互、离线缓存、数据保护）
3. 仅提交公开仓库允许目录，推送 `main`
4. 若变更包含 `web-experience/` 或工作流文件：等待 GitHub Actions 发布，校验线上 URL，并运行线上端到端回归
5. 若私有工作区有变更：提交并推送私有仓库

只改开发文档时可使用：

```bash
bash scripts/iteration-closeout.sh --release --message "<说明>" --skip-tests
```

只同步产品资料/私有工作区时使用：

```bash
bash scripts/iteration-closeout.sh --workspace --message "<说明>"
```

## 约束

- 测试失败不得跳过或伪造通过，先修复再交付。
- 不要用脚本提交与本次迭代无关的文件。
- 发布后必须确认线上 URL 可访问；无法确认时明确说明。
- 用户只需描述本次任务，无需重复“检查、推送、发布、验证、同步”步骤。