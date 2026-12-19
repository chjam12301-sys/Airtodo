# 部署与回滚

状态：现行｜托管：GitHub Pages（免费）｜更新：2026-12-19

## 1. 发布链路

源代码位于 `web-experience/`，GitHub Actions 在 main 分支相关文件变化时发布。工作流只上传该目录，不打包 Flutter 构建产物、密钥或本机数据。

```text
本地提交 → main → GitHub Actions
         → configure-pages → upload-pages-artifact → deploy-pages
         → https://<account>.github.io/Airtodo/
```

## 2. 发布前检查

- [ ] 入口 `index.html` 存在，资源全部使用相对路径。
- [ ] manifest 与 Service Worker 版本已按需更新。
- [ ] 无远程密钥、用户正文、`.env`、数据库文件。
- [ ] 自动语法检查和关键流程通过。
- [ ] 文档中的版本、变更和回滚点已更新。

## 3. 缓存策略

HTML 使用短缓存语义；静态缓存名包含应用版本。Service Worker 安装时预缓存入口、manifest 与图标，激活时删除同应用旧缓存。不得永久保留所有历史版本。

## 4. 回滚

1. 在提交历史中定位上一个可用版本。
2. 仅回退 `web-experience/` 与必要工作流文件，不回滚无关 PRD 或设计资料。
3. 提升静态缓存版本，避免旧 Service Worker 继续提供旧资源。
4. 重新发布并验证 Android 首屏、创建和读取。
5. 在变更记录写明回滚原因、影响范围和恢复版本。

## 5. 数据边界

GitHub Pages 只托管静态代码。用户创建的数据留在各自浏览器，不进入 GitHub、Actions 日志或 Pages 服务器。清理站点数据会丢失体验内容，发布新版本不会主动清空用户数据。

## 6. 首次发布记录

- 状态：已上线并完成线上移动视口自动验证。
- 体验地址：`https://chjam12301-sys.github.io/Airtodo/`。
- 源代码仓库：`https://github.com/chjam12301-sys/Airtodo`。
- 分支与发布提交：`main` / `a2f6cf3`（Add Android PWA experience and development docs）。
- 托管方式：GitHub Pages，`build_type=workflow`，HTTPS 强制开启。
- 首次 Actions 运行：`50484703180`，部署成功。
- 首次发布回滚点：本提交即首个可运行版本；后续版本应记录新的上一可用提交，不以空仓库作为应用回滚目标。
- 线上验证：快速创建、AI 独立 Sheet、完成撤销、Focus 与重新规划、刷新持久化、离线重载及 360／390／412px 宽度检查通过。

GitHub Actions 首次运行报告其官方 Action 的 Node.js 20 弃用提示；本次发布未因此失败。后续升级工作流 Action 版本时单独验证，不与产品交互变更混发。
