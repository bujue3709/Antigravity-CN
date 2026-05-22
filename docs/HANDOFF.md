# 维护交接说明

## 当前状态

- Antigravity `2.0.1` 已验证可用
- 默认安装模式：`stable-shell + bundle-ui`
- 可选实验模式：`-EnableDomFallback`
- 回滚命令：`scripts/apply-2.0.1.ps1 -Restore`

## 关键文件

- `scripts/apply-2.0.1.ps1`
  - 2.0.1 主安装入口
  - 负责抓取 `/main.js`、生成汉化 bundle、修改 `app.asar`、写入状态和回滚
- `scripts/translate_ui.py`
  - 静态 UI bundle 翻译规则
- `patches/customScheme.ai-ui.js`
  - `agy-ui://` 协议和 `/main.js` 定向重定向
- `patches/domTranslator.js`
  - 可选 DOM 动态补翻译
- `docs/INSTALL.md`
  - 面向用户的安装和回滚说明
- `docs/UPGRADE-STRATEGY.md`
  - 后续版本适配流程

## 设计取舍

1. 默认不启用 DOM fallback。
   这样能降低误翻代码、日志、模型输出和用户内容的风险。

2. 不修改 `language_server.exe`。
   当前方案只处理 Electron 外壳和前端 bundle，避免二进制硬改。

3. 不直接使用旧版 `resources/app/out`。
   Antigravity `2.0.1` 已经没有该目录。

4. 备份写入项目内。
   避免污染安装目录，也方便追踪和回滚。

## 参考仓库

- [kakarotto-baroko/antigravity-2.0-zhcn](https://github.com/kakarotto-baroko/antigravity-2.0-zhcn)
  - 贡献了核心思路：定向重定向 `/main.js`，避免全局劫持 HTTPS。
- [V4lu3/antigravity-chinese](https://github.com/V4lu3/antigravity-chinese)
  - 贡献了补充思路：外壳汉化范围和 DOM 运行时翻译。

## 后续维护建议

1. Antigravity 更新后先运行 `-ShellOnly`。
2. 确认可启动后再运行默认模式。
3. 只有残留动态英文较多时才测试 `-EnableDomFallback`。
4. 新增残留英文优先补 `scripts/translate_ui.py`。
5. 误翻问题优先修 `patches/domTranslator.js` 的跳过规则。
