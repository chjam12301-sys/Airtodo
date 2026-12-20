# Airtodo Android 网页体验版

本目录是独立、无构建步骤的静态 PWA 体验版。完整运行、检查、测试、发布和文档地图见 [开发入口](../docs/development/README.md)。

## 快速运行

```bash
cd web-experience
python3 -m http.server 4173
```

打开 `http://localhost:4173`。离线能力需要 HTTP(S)，不要直接双击 HTML。

## 静态检查

```bash
node web-experience/scripts/check.mjs
```

## 目录

- `index.html`：页面、样式、交互和本机数据逻辑。
- `manifest.webmanifest`：PWA 安装信息。
- `sw.js`：静态资源离线缓存；修改体验版时同步提升缓存版本。
- `assets/`：应用图标。
- `scripts/check.mjs`：内联脚本、Service Worker、manifest 与图标检查。

## 数据与边界

数据键名 `airtodo.experience.v1`，只保存在当前浏览器。高版本、损坏或不可用存储会阻断写入并保留原数据；重置必须由用户确认。真实账号、云同步、系统日历、通知、附件读取和模型调用不在体验版内。

## 迭代收尾

修改完成后在仓库根执行：

```bash
bash scripts/iteration-closeout.sh --release --message "<本次变更摘要>"
```

脚本自动完成检查、本地/线上回归、提交推送与 Pages 发布校验；默认流程见根目录 `AGENTS.md`。
