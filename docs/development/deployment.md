# Airtodo：发布与回滚

状态：现行｜目标环境：GitHub Pages（免费 HTTPS）｜更新：2026-12-20

## 1. 发布物与边界

- 发布目录：`web-experience/`。
- 发布内容：`index.html`、`manifest.webmanifest`、`sw.js`、`assets/`、`scripts/`。
- 不发布：`app/` Flutter 原型、用户本机数据、密钥、本机数据库、测试临时文件。
- 目标环境：GitHub Pages 静态站点，入口 `https://chjam12301-sys.github.io/Airtodo/`。

## 2. 发布前检查

- [ ] `index.html` 存在，资源全部使用相对路径，无远程字体/脚本依赖。
- [ ] `node web-experience/scripts/check.mjs` 通过。
- [ ] manifest 与 Service Worker 缓存版本已更新（当前 `airtodo-experience-v0.1.2`）。
- [ ] 无密钥、用户正文、`.env`、数据库文件。
- [ ] 核心交互与数据保护流程通过。
- [ ] 文档中的版本、当前事实和回滚点已更新。
- [ ] 只暂存本任务相关文件，不把仓库中其他未跟踪文件混入提交。

## 3. 缓存策略

- 导航请求采用网络优先，成功时更新缓存的 `index.html`；离线时回退缓存页面。
- 静态资源缓存优先并回填；缓存名包含应用版本。
- Service Worker 激活时删除同应用旧缓存（`airtodo-experience-` 前缀），保留其他来源缓存。
- 修改体验版代码时同步提升 `sw.js` 的 `CACHE` 版本。

## 4. 发布步骤

```text
本地修改 → check.mjs + Playwright 验证 → git commit → git push origin main
         → GitHub Actions「Deploy Airtodo experience to GitHub Pages」
         → configure-pages → upload-pages-artifact → deploy-pages
         → 验证线上 URL
```

工作流文件：`.github/workflows/experience-pages.yml`。仅在 `main` 上 `web-experience/**` 或工作流文件变化时触发，也支持手动 `workflow_dispatch`。

标准迭代收尾由 `bash scripts/iteration-closeout.sh --release --message "<说明>"`（或 `--all`）自动执行：先跑静态检查与本地完整 e2e，再提交允许目录并推送，按需等待 Actions 发布、校验线上 URL 并跑线上冒烟回归；发布级验证加 `--full-online` 跑线上完整回归。

## 5. 发布后验证

- HTTPS 可访问，页面标题与首屏正常。
- 常规迭代自动跑线上冒烟；发版前跑完整线上回归：五 Tab、快速创建、AI Sheet、Focus、重新规划、刷新持久化、离线重载。
- 数据保护分支：高版本、损坏数据、存储不可用、存储写入失败回滚。
- 360 / 390 / 412px 宽度无横向溢出、无未处理脚本错误。
- 区分 Actions 成功与用户真实可用，不只看工作流状态。

## 6. 回滚

1. 在提交历史中定位上一个可用版本（当前上一稳定版本：`6baffcd`）。
2. 仅回退 `web-experience/` 与必要工作流文件，不回滚无关 PRD 或设计资料。
3. 确保 `sw.js` 缓存版本更新，避免旧 Service Worker 继续提供旧资源。
4. 重新发布并验证首屏、创建、读取、刷新持久化与目标平台。
5. 在 GitHub Release / 提交记录中写明回滚原因、影响范围与恢复版本。

## 7. 数据边界

GitHub Pages 只托管静态代码。用户创建的数据留在各自浏览器 `localStorage`，不进入 GitHub、Actions 日志或 Pages 服务器。清理站点数据会丢失体验内容，发布新版本不会主动清空用户数据；不兼容数据保护逻辑会阻止旧客户端静默覆盖。

## 8. 发布记录

- 当前线上版本：v0.1.2（schema v1）。
- 体验地址：`https://chjam12301-sys.github.io/Airtodo/`。
- 源代码仓库：`https://github.com/chjam12301-sys/Airtodo`。
- 托管方式：GitHub Pages，`build_type=workflow`，HTTPS 强制开启。
- 上一稳定版本：`7822de7`（fix: guard local data and align development docs，v0.1.1）。
- 首次发布提交：`a2f6cf3`（Add Android PWA experience and development docs）。
- 当前版本代码提交：`d692175`（fix: collapse empty capture composer when keyboard hides or focus leaves）。
- Actions 运行：workflow `experience-pages.yml`；API 受 403 限流未记录运行号，发布证据以线上站点内容与线上 e2e 为准。

## 9. 最近一次发布（v0.1.2）

- 触发原因：修复空捕获框在软键盘收起或失焦后不缩回收起态的问题；类型菜单与 composer 内点击不误折叠。
- 线上版本核对：`sw.js` 缓存为 `airtodo-experience-v0.1.2`，页面显示 `Airtodo Experience v0.1.2`，线上 `index.html` 包含折叠逻辑代码。
- 本地验证：静态检查通过；Playwright 移动视口回归新增「空框失焦自动缩回、草稿非空保留」用例，五 Tab、快速创建、详情与子任务、完成撤销、闪念、独立 AI Sheet、Focus 卡住与重新规划、刷新持久化、离线重载、360/390/412px 无溢出、无未处理脚本错误全部通过；数据保护五项 DG-1 至 DG-5 全部通过。
- 线上验证：GitHub Pages 同一套 Playwright 脚本核心交互与数据保护五项复查通过。
- 已知限制：真实 Android 真机的软键盘收起时机、系统返回、主屏幕安装和字体放大仍需人工确认。

## 9.1 上一次发布（v0.1.1）

- 触发原因：修正本地数据高版本/损坏覆盖风险，并按产品开发 SOP 收敛开发文档。
- 线上版本核对：`sw.js` 缓存为 `airtodo-experience-v0.1.1`，页面显示 `Airtodo Experience v0.1.1`。
- 线上验证（GitHub Pages 与本地同一套 Playwright 移动视口脚本）：五 Tab、快速创建、详情与子任务、完成撤销、闪念、独立 AI Sheet、Focus 卡住与重新规划、刷新持久化、离线重载、360/390/412px 无溢出、无未处理脚本错误全部通过；数据保护五项 DG-1 至 DG-5 全部通过。
- 已知限制：真实 Android 设备上的软键盘、触摸、系统返回、主屏幕安装和字体放大仍需人工确认。

## 10. 发布备注

GitHub Actions 官方 Action 的 Node.js 20 弃用提示不影响当前发布；后续升级 Action 版本时单独验证，不与产品交互变更混发。