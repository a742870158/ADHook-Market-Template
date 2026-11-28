# 工具链来源与同步

本目录的 `plugin_package.py` 与 `plugin-tools/*.java` 是 **ADHook 底座 / 插件仓库同路径文件的逐字节副本**。

- 上游：`ADHook/tools/plugin_package.py`、`ADHook/tools/plugin-tools/`
  （插件仓库 `ADHook-Plugin-Pack` 的 `tools/` 与底座保持同一版本，可直接从任一仓库取）。
- 当前同步版本：ABI 2（`PLUGIN_ABI = 2`），与 `ADHook` 公共仓库 `f0b3d3a` 的 `tools/plugin_package.py`
  sha256 `5458a95da6967b4efecd2e0e7daf67375974cee038ed01c443d2f2df1048a827` 一致。
- 工具链探测完全由环境变量驱动（`JAVA_HOME` / `ANDROID_HOME` / `ANDROID_SDK_ROOT` /
  `ADHOOK_PLUGIN_JAVA_HOME` / `ADHOOK_PLUGIN_ANDROID_SDK` / `ADHOOK_PLUGIN_ANDROID_JAR` /
  `ADHOOK_PLUGIN_D8`），仓库里不写任何本机绝对路径。

商店只用到其中的 `index`（校验签名 + 生成索引）与 `verify`（只读验签）两个子命令，
不需要 Android SDK：`index`/`verify` 只依赖 Python 3.11（仅标准库）与 JDK 17+（`PluginKeyTool`）。

不要在这里改工具逻辑：需要新能力时先改上游，再把整个 `tools/` 覆盖回本目录，
并同步更新上面记录的 sha256。
