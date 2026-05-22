# 安装与回滚

本文档适用于 Windows 版 Antigravity `2.0.1`。

## 前置条件

- 已安装 Antigravity `2.0.1`
- 已安装 Node.js
- 可用 PowerShell
- 安装前请彻底退出 Antigravity

默认安装路径：

```text
C:\Users\<用户名>\AppData\Local\Programs\antigravity
```

如果安装在其他路径，请使用 `-AntigravityPath` 指定。

## 推荐安装

在项目根目录运行：

```powershell
cd "D:\vibecode\Antigravity 汉化"
powershell -ExecutionPolicy Bypass -File .\scripts\apply-2.0.1.ps1
```

默认启用：

- `stable-shell`：菜单、托盘、更新提示、退出确认、首次引导
- `bundle-ui`：抓取 `/main.js`，生成并重定向到汉化 bundle

## 分层安装

只安装外壳汉化：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\apply-2.0.1.ps1 -ShellOnly
```

启用 DOM 动态补翻译：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\apply-2.0.1.ps1 -EnableDomFallback
```

`-EnableDomFallback` 会向 `dist/preload.js` 注入 `patches/domTranslator.js`。它能补翻译运行时动态文本，但存在误翻代码块、日志、模型输出或用户内容的风险。脚本已经跳过 `code`、`pre`、`textarea`、Monaco 编辑器和终端区域，仍建议逐页检查。

## 手动指定 main.js

如果自动发现本地端口失败，可以先启动 Antigravity，从日志中找到本地地址，再传入：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\apply-2.0.1.ps1 -MainJsUrl "https://127.0.0.1:56767/main.js"
```

也可以传入已下载的 bundle：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\apply-2.0.1.ps1 -MainJsPath "D:\path\to\main.js"
```

## 自定义安装路径

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\apply-2.0.1.ps1 -AntigravityPath "D:\Programs\antigravity"
```

## 验证

启动 Antigravity 后检查：

- 主界面导航、设置页、项目页显示中文
- 菜单、托盘、更新提示、退出确认显示中文
- `%APPDATA%\Antigravity\logs\main.log` 出现 `Serving translated AI UI bundle`
- 应用可以正常启动、退出、重启
- 如果启用 `-EnableDomFallback`，检查代码块、终端、日志和模型输出没有明显误翻

## 回滚

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\apply-2.0.1.ps1 -Restore
```

回滚依赖：

```text
releases/install-state-2.0.1.json
```

脚本会根据状态文件恢复对应的 `backups/app.asar.<时间戳>.bak`。

## 本地生成物

以下内容不应上传到 GitHub，已在 `.gitignore` 中忽略：

- `work/`
- `backups/`
- `releases/`
- `*.asar`
- `*.bak`
- `*.tmp`
- `*.log`
