# Airtodo Android 网页体验版

## 本地运行

```bash
cd /Users/sunnycao/Airtodo/web-experience
python3 -m http.server 4173
```

用 `http://localhost:4173` 打开。不要直接双击 HTML 验证 Service Worker；离线安装需要 HTTP(S) 环境。

## 体验范围

- 五个一级 Tab与本机持久化。
- 快速创建与 AI 辅助 Sheet（本地规则模拟）。
- 待办详情、子任务、完成撤销、闪念转待办。
- Focus、重新规划、项目、日历、看板、怪兽肚子。
- PWA 安装与静态资源离线缓存。

不包含真实登录、云同步、系统日历、通知、附件读取和模型调用。详细边界见 `../docs/development/`。

## 目录

- `index.html`：页面、样式、交互和本机数据逻辑。
- `manifest.webmanifest`：安装信息。
- `sw.js`：静态资源离线缓存，升级时同步提升缓存版本。
- `assets/`：应用图标。

## 数据说明

键名 `airtodo.experience.v1`。刷新不丢数据；清理浏览器站点数据会删除体验内容。恢复演示或清空数据必须从应用内菜单主动触发。
