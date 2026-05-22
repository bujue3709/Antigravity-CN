# 升级策略

本项目采用分层维护，避免 Antigravity 更新后因为单点补丁失效导致无法启动。

## 分层模型

### stable-shell

低风险外壳汉化层，修改 `app.asar` 中的 Electron 主进程/外壳文件：

- `dist/menu.js`
- `dist/main.js`
- `dist/tray.js`
- `dist/updater.js`
- `dist/ideInstall/wizardHtml.js`

适配新版本时先验证这一层。

### bundle-ui

主界面静态 bundle 汉化层：

- 抓取当前本地服务的 `/main.js`
- 用 `scripts/translate_ui.py` 生成 `%APPDATA%\Antigravity\zh_cn_ui_main.js`
- 通过 `patches/customScheme.ai-ui.js` 只重定向 `https://127.0.0.1:*/main.js`

这一层借鉴 [kakarotto-baroko/antigravity-2.0-zhcn](https://github.com/kakarotto-baroko/antigravity-2.0-zhcn) 的定向重定向方案。

### dom-fallback

可选动态补翻译层：

- 注入 `patches/domTranslator.js` 到 `dist/preload.js`
- 运行时翻译 DOM 文本、placeholder、title、aria-label
- 跳过代码块、编辑器、终端、textarea 等高风险区域

这一层借鉴 [V4lu3/antigravity-chinese](https://github.com/V4lu3/antigravity-chinese) 的 DOM 翻译思路，但默认不强制启用。

## 新版本适配流程

1. 记录新版 Antigravity 版本、`app.asar` SHA256、`/main.js` SHA256。
2. 运行 `-ShellOnly`，确认外壳文件路径仍存在且应用可启动。
3. 运行默认模式，确认 `main.log` 出现 `Serving translated AI UI bundle`。
4. 逐页检查设置、项目、对话、权限、账号、快捷键等页面。
5. 如果残留英文来自静态 bundle，优先补 `scripts/translate_ui.py`。
6. 如果残留英文来自运行时拼接，再补 `patches/domTranslator.js`。
7. 如果出现误翻，先执行 `-Restore`，再逐层缩小范围验证。

## 验证命令

```powershell
python -m py_compile .\scripts\translate_ui.py
node --check .\patches\domTranslator.js
powershell -ExecutionPolicy Bypass -File .\scripts\apply-2.0.1.ps1 -ShellOnly
powershell -ExecutionPolicy Bypass -File .\scripts\apply-2.0.1.ps1
```

需要更高覆盖率时再验证：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\apply-2.0.1.ps1 -EnableDomFallback
```

## 发布前检查

- `.gitignore` 确认忽略 `work/`、`backups/`、`releases/`
- 不提交本机 `app.asar`
- 不提交抓取到的 `/main.js`
- README 中标明已验证版本和参考仓库
- CHANGELOG 中记录适配版本和验证结果
