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
