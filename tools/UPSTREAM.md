# 工具链来源与同步

本目录的 `plugin_package.py` 与 `plugin-tools/*.java` 是 **ADHook-Plugins 仓库同路径文件的逐字节副本**
（上游：`ADHook-Plugins/tools/plugin_package.py`、`ADHook-Plugins/tools/plugin-tools/`）。

复制来源 commit：`8a51de6`（ADHook-Plugins `main`）。

商店只用到其中的 `index`（校验签名 + 生成索引）与 `verify`（只读验签）两个子命令。
不要在这里改工具逻辑：需要新能力时先改上游，再整体覆盖本目录。

运行环境：Python 3.11（仅标准库）+ JDK 17+（验签由 `PluginKeyTool` 完成，不需要 Android SDK）。
