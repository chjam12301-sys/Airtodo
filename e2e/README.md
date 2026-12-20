# Airtodo 体验版端到端测试

位于仓库根的 `e2e/`，不随 `web-experience/` 上传到 GitHub Pages。

## 运行

```bash
cd e2e
npm install
npm test
```

脚本会启动本地静态服务器 `127.0.0.1:4173`，依次运行核心交互回归与数据保护专项。测试在线版本：

```bash
npm run test:online
```

## 环境变量

- `CHROME_PATH`：浏览器可执行路径；默认 Mac 使用 Google Chrome，Linux 使用 `/usr/local/bin/chromium`。
- `TEST_BASE_URL`：测试目标地址；不设置时使用本地静态服务器。
- `SCREENSHOT_PATH`：核心回归最后的截图输出路径；默认写到系统临时目录。