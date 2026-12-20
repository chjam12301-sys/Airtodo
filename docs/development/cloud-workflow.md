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

验证线上版本：

```bash
cd /home/user/Airtodo/e2e
npm run test:online
```

默认迭代收尾命令（无需用户重复说明）：

```bash
bash /home/user/Airtodo/scripts/iteration-closeout.sh --all --message "<本次变更摘要>"
```

仓库根目录 `AGENTS.md` 已把该脚本约定为默认收尾流程：静态检查、本地 e2e、公开仓库提交推送、按需等待 GitHub Actions 发布与线上验证、私有工作区同步都会自动执行。

## 4. 手机端操作

在豆包 App 打开「工作任务」模式，选择「云电脑」，发送下面的固定指令（只需替换「任务」部分）：

```text
项目：/home/user/Airtodo
产品资料：/home/user/Airtodo-workspace

先执行 bash /home/user/airtodo-sync.sh，并阅读 /home/user/Airtodo/AGENTS.md、/home/user/Airtodo/docs/development/README.md 与 product-development-sop 技能。

任务：<例如：优化 NOW 页待办卡片信息密度，先给方案，确认后更新设计稿、PRD 与线上体验版。>
```

不需要在 prompt 里写检查、推送、发布、验证、同步步骤；它们属于默认收尾流程。

## 5. 常见问题

- 云电脑拉取失败：确认能访问 `ssh.github.com:443`，并检查 `/home/user/.ssh/airtodo_public`、`/home/user/.ssh/airtodo_private` 是否存在且权限为 600。
- 公开仓库改动没有上线：检查提交是否推送成功，以及变更是否包含 `web-experience/**` 或工作流文件；仅有 `docs/development/` 或 `e2e/` 变更不会触发 Pages 发布。
- 测试失败：先运行 `bash scripts/iteration-closeout.sh --check` 定位是本地构建还是线上版本；不要跳过失败测试直接推送。
- 手机端看不到文件：确认选择的是「云电脑」而不是「本地电脑」，并要求助手按固定指令先执行同步脚本。