# 变更记录

## 0.2.0 - Antigravity 2.0.1 验证版

- 新增 `scripts/apply-2.0.1.ps1`
- 适配 Antigravity `2.0.1` 的 `resources/app.asar` 结构
- 移除对旧版 `resources/app/out/nls.messages.json` 路径的依赖
- 默认启用 `stable-shell + bundle-ui`
- 支持 `-ShellOnly` 只应用外壳汉化
- 支持 `-EnableDomFallback` 启用 DOM 动态补翻译
- 支持 `-Restore` 根据状态文件回滚
- 将备份写入项目内 `backups/`
- 将运行状态写入 `releases/install-state-2.0.1.json`
- 新增可读 DOM 翻译器 `patches/domTranslator.js`
- 更新 README、安装文档、升级策略和贡献说明

## 参考来源

- 参考 [kakarotto-baroko/antigravity-2.0-zhcn](https://github.com/kakarotto-baroko/antigravity-2.0-zhcn)：
  - `agy-ui://` 协议
  - `/main.js` 定向重定向
  - 静态 bundle 翻译流程
- 参考 [V4lu3/antigravity-chinese](https://github.com/V4lu3/antigravity-chinese)：
  - 外壳汉化覆盖范围
  - `preload.js` DOM 动态翻译思路
  - 菜单、托盘、更新、退出确认、首次引导的补丁位置

## 0.1.0 - 初始参考版本

- 保留原参考仓库中的基础翻译资源
- 保留旧版脚本作为参考，不推荐在 Antigravity `2.0.1` 上直接使用
