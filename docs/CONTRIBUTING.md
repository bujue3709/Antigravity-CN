# 贡献说明

欢迎提交翻译修正、版本适配和安装脚本改进。

## 修改翻译

优先修改：

- `scripts/translate_ui.py`：静态 `/main.js` bundle 文案
- `patches/domTranslator.js`：运行时动态文案和拼接文案
- `translations/`：基础翻译资源和扩展资源

如果一个文案能通过静态 bundle 修复，不要优先放进 DOM fallback。DOM fallback 只用于运行时拼接、懒加载或无法稳定命中的文本。

## 修改安装逻辑

主要入口是：

```text
scripts/apply-2.0.1.ps1
```

修改时请保持：

- 默认模式不启用 DOM fallback
- 每次写入 `app.asar` 前先备份
- `-Restore` 可用
- 不直接依赖旧版 `resources/app/out`
- 不把本机生成物写入仓库

## 验证

提交前至少运行：

```powershell
python -m py_compile .\scripts\translate_ui.py
node --check .\patches\domTranslator.js
```

如修改 PowerShell 脚本，请运行语法检查：

```powershell
$errors=$null
$tokens=$null
[System.Management.Automation.Language.Parser]::ParseFile(
  ".\scripts\apply-2.0.1.ps1",
  [ref]$tokens,
  [ref]$errors
) | Out-Null
$errors
```

## 参考与署名

如果提交内容来自或明显借鉴其他项目，请在 PR 或提交说明中标明来源。

本项目已明确参考：

- [kakarotto-baroko/antigravity-2.0-zhcn](https://github.com/kakarotto-baroko/antigravity-2.0-zhcn)
- [V4lu3/antigravity-chinese](https://github.com/V4lu3/antigravity-chinese)

## 不提交的内容

以下内容是本机生成物，不应提交：

- `work/`
- `backups/`
- `releases/`
- `*.asar`
- `*.bak`
- 抓取到的 `/main.js`
- 本机日志和缓存
