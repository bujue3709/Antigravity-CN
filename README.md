# Antigravity 中文本地化 (更新至2.0.1)

面向 Windows 版 Antigravity `2.0.1` 的中文本地化补丁。当前流程已在本机验证可用，覆盖 Electron 外壳、主界面静态 bundle，并提供可选 DOM 动态补翻译。

> 本项目仅用于学习、研究和个人本地化。Antigravity 及相关商标、软件权利归原权利方所有。

## 状态

- 已验证版本：Antigravity `2.0.1`
- 平台：Windows
- 默认模式：`stable-shell + bundle-ui`
- 可选模式：`dom-fallback`
- 回滚：支持

## 功能

- 汉化菜单、托盘、更新提示、退出确认和首次引导
- 抓取当前本地服务的 `/main.js`，生成汉化后的 `zh_cn_ui_main.js`
- 通过 `agy-ui://` 只重定向 `https://127.0.0.1:*/main.js`
- 可选注入 DOM 动态翻译器，补充翻译动态文本、placeholder、title、aria-label
- 每次应用前备份 `app.asar` 到项目内 `backups/`
- 写入安装状态到 `releases/install-state-2.0.1.json`

## 快速使用

关闭 Antigravity 后，在该项目根目录执行：

```powershell
cd "你的项目路径"
powershell -ExecutionPolicy Bypass -File .\scripts\apply-2.0.1.ps1
```

只验证低风险外壳汉化：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\apply-2.0.1.ps1 -ShellOnly
```

启用实验性的 DOM 动态补翻译：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\apply-2.0.1.ps1 -EnableDomFallback
```

回滚：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\apply-2.0.1.ps1 -Restore
```

详细说明见 [docs/INSTALL.md](docs/INSTALL.md)。

## 项目结构

- `scripts/apply-2.0.1.ps1`：Antigravity 2.0.1 安装、回滚和分层补丁入口
- `scripts/translate_ui.py`：`/main.js` 静态 bundle 翻译脚本
- `patches/customScheme.ai-ui.js`：`/main.js` 定向重定向补丁
- `patches/customScheme.core.js`：保留原始自定义协议行为的核心模板
- `patches/domTranslator.js`：可选 DOM 动态补翻译脚本
- `translations/`：基础翻译资源和扩展翻译资源
- `docs/`：安装、升级、贡献和变更文档

## 参考仓库

本项目参考并吸收了以下开源项目的思路和资源：

- [kakarotto-baroko/antigravity-2.0-zhcn](https://github.com/kakarotto-baroko/antigravity-2.0-zhcn)
  - 参考点：`agy-ui://` 协议、只重定向 `/main.js` 的安全注入方式、`translate_ui.py` 静态 bundle 翻译思路、兼容性记录思路。
- [V4lu3/antigravity-chinese](https://github.com/V4lu3/antigravity-chinese)
  - 参考点：Electron 外壳文案覆盖范围、`preload.js` DOM 动态补翻译思路、菜单/托盘/更新/退出确认/首次引导的汉化位置。

本项目在上述基础上做了 `2.0.1` 结构适配、项目内备份、分层安装、显式回滚和 DOM fallback 风险隔离。

## 文档

- [安装与回滚](docs/INSTALL.md)
- [2.0.1 验证记录](docs/INSTALL-2.0.1.md)
- [升级策略](docs/UPGRADE-STRATEGY.md)
- [贡献说明](docs/CONTRIBUTING.md)
- [变更记录](docs/CHANGELOG.md)

## 许可

本项目采用 MIT 协议。参考项目的原始版权和许可证归其各自作者所有。
