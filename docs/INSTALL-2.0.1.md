# Antigravity 2.0.1 验证记录

当前项目已完成 Antigravity `2.0.1` 本机验证，可以使用。

## 已验证内容

- `stable-shell` 外壳汉化可用
- `bundle-ui` 主界面 bundle 汉化可用
- `-Restore` 回滚路径可用
- 项目内备份和状态记录可用

## 默认流程

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\apply-2.0.1.ps1
```

执行内容：

1. 发现或启动 Antigravity 本地服务。
2. 下载 `https://127.0.0.1:<port>/main.js` 到 `work/`。
3. 使用 `scripts/translate_ui.py` 生成 `%APPDATA%\Antigravity\zh_cn_ui_main.js`。
4. 使用 `node --check` 校验生成的 bundle。
5. 关闭 Antigravity 后备份 `resources\app.asar` 到 `backups/`。
6. 解包 `app.asar` 到 `work/app.asar.extracted`。
7. 汉化 `dist/menu.js`、`dist/main.js`、`dist/tray.js`、`dist/updater.js`、`dist/ideInstall/wizardHtml.js`。
8. 替换 `dist/customScheme.js`，只重定向 `/main.js`。
9. 重打包 `app.asar`。
10. 写入 `releases/install-state-2.0.1.json`。

## 可选 DOM fallback

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\apply-2.0.1.ps1 -EnableDomFallback
```

该模式会额外注入 `patches/domTranslator.js` 到 `dist/preload.js`，用于补翻译运行时动态文本。它借鉴了 [V4lu3/antigravity-chinese](https://github.com/V4lu3/antigravity-chinese) 的 DOM 动态翻译思路，并增加了跳过代码、编辑器、终端等区域的保护。

## 参考实现

- [kakarotto-baroko/antigravity-2.0-zhcn](https://github.com/kakarotto-baroko/antigravity-2.0-zhcn)：提供了 `agy-ui://` 定向重定向 `/main.js` 的核心思路。
- [V4lu3/antigravity-chinese](https://github.com/V4lu3/antigravity-chinese)：提供了更完整的外壳汉化范围和 DOM 动态补翻译思路。

## 注意事项

- Antigravity 自动更新可能覆盖 `app.asar`，更新后需要重新运行脚本。
- 新版本不应直接套用旧版 hash 或旧路径。
- DOM fallback 是提高覆盖率的实验层，发布时建议标注风险。
