# ADHook 插件商店模板

这是一个**静态插件商店**的可部署模板：仓库根目录就是站点根，发布后得到

```text
https://<你的域名或 github.io>/<仓库>/
  index.json          ← 商店索引（ADHook 认这个）
  plugins/<id>-<version>.zip + 同名 .json
```

用户在 ADHook → 插件 → 市场 →「添加来源」里填你的 `index.json` 完整地址，就能浏览、下载、验签安装。
商店只负责**发现 + 分发**：安装不会自动勾选 LSPosed 作用域，也不会替你开启插件的功能规则。作用域内通用 Hook 默认执行，宿主数据默认按调用者自有包授权；插件安装后默认启用，功能规则需在应用详情逐个开启。

## 三步开张（GitHub Pages）

1. **改地址**：把 [store.properties](store.properties) 的 `base-url` 改成你的真实站点地址
   （GitHub Pages 形如 `https://<账号>.github.io/<仓库>`，不要带结尾斜杠、不要带查询参数）。
2. **启用 Pages**：仓库 Settings → Pages → Build and deployment → Source 选 **GitHub Actions**
   （`store.properties` 保持默认 `deploy-target=pages`）。
3. **push**：workflow 会重建 `index.json`、校验所有 zip、部署 Pages。

> 第一次部署前 `index.json` 是空商店（合法状态），部署后「添加来源」能看到 0 个插件。

## 部署到 EdgeOne Makers（腾讯云）

仓库本身就是站点根：`index.json` 与 `plugins/` 已经在仓库里，**不需要构建命令、不需要 Node**。
EdgeOne Makers（原 EdgeOne Pages）可以两种方式接入：

**方式 A：导入 Git 仓库（推荐，push 即自动部署）**

1. EdgeOne 控制台 → Makers → 创建项目 → 导入 Git 仓库 → 授权 GitHub 并选择本仓库；
2. 构建设置：框架选「其他/None」，**构建命令留空**，**输出目录填 `/`**（仓库根）；
3. 把 `store.properties` 的 `deploy-target` 改成 `edgeone`，页面上会得到项目域名
   （形如 `https://<项目名>.<平台域名>`）；把它填回 `base-url` 并提交；
4. 之后每次 push 到 main 都会触发 EdgeOne 重新部署；GitHub Actions（本仓库 workflow）只做
   索引重建与 zip 验签，不再部署 GitHub Pages。

**方式 B：控制台「直接上传」**

把仓库内容（`index.json` + `plugins/`）打成 zip 上传成一个新项目；每次更新插件后重新上传。
适合先验证流程，长期维护仍建议用方式 A。

> [!IMPORTANT]
> **中国大陆访问限制**：EdgeOne 的默认项目域名在中国大陆不能稳定访问（大陆加速区只有 3 小时有效的
> 系统预览链接；「全球可用区（不含中国大陆）」则大陆网络直接 401）。商店要给国内用户长期使用，
> 必须绑定**已完成 ICP 备案的自定义域名**（大陆/全球加速区均要求备案）。只用默认域名时，
> 请把它当作预览/境外访问入口，不要写进面向国内用户的安装说明。

`index.json` 里的 `zipUrl` 默认是相对索引的 `plugins/<file>`，所以**更换域名不需要重新生成索引内容**，
只需要同步 `store.properties` 的 `base-url`（它参与校验，不参与 zipUrl 生成）。

## 环境要求

| 组件 | 版本 | 用途 |
| --- | --- | --- |
| Python | **3.11+**（仅标准库） | 索引生成与校验 |
| JDK | **17+** | 验签（`PluginKeyTool`） |
| GitHub 仓库 + Pages | — | 托管 `index.json` 与 zip |

如果已经按插件模板的 `install-env` 装过环境，本仓库会自动复用同一个目录 `~/ADHookDev`
（`scripts/dev-env.sh` / `.ps1` 负责发现），无需重复安装；否则自备 JDK 17+ 与 Python 3.11+ 即可。
不需要 Android SDK：商店只做校验与分发。CI 会自动安装 JDK 17 与 Python 3.11。

## 上架一个插件

```text
plugins/
  com.adhook.plugin.demo-0.1.0.zip     ← 插件包
  com.adhook.plugin.demo-0.1.0.json    ← 发布元数据（由插件构建工具产出，必须同名配对）
```

1. 在插件仓库执行 `./build.ps1`（或 `build.sh`）得到 `dist/<id>-<version>.zip` + 同名 `.json`；
2. 两个文件一起复制到本仓库 `plugins/`；
3. 本地跑一次 `scripts/build-index.ps1`（或 `build-index.sh`）重建 `index.json`；
4. 提交并 push，CI 会再次校验并部署。

**为什么必须带 json**：索引里的 `sha256`、`size`、发布者公钥、`versionCode` 都从这份元数据与 zip 内的
`plugin.json` 双向核对；只放 zip 会被工具拒绝（`missing release metadata`）。

## 商店的硬规则（工具与 CI 会强制）

| 规则 | 说明 |
| --- | --- |
| 只收签名包 | `index` 会验 ECDSA P-256 签名；未签名包必须先在插件侧签名 |
| zip 与 json 配对 | 名字必须一致，字段必须与 zip 内清单一致 |
| `versionCode` 递增 | 同版本重发不同字节视为冲突，必须升版本 |
| 不覆盖已发布 zip | 客户端按索引 `sha256` 校验，替换同名文件会让老客户端校验失败 |
| 一个宿主一个插件 | 同包名的两个插件用户只能装一个，上架前先确认不冲突 |

## 版本更新

1. 插件侧改版本号并重新构建（签名 zip 的 sha256 每次不同，这是正常的）；
2. 把新 zip + json 放进 `plugins/`，并移除同一插件的旧版本文件（索引要求同一插件只收录一个版本；需要回退时替换回旧版并重建索引）；
3. 重跑索引脚本并提交。

## 多个发布者

一个商店可以同时收录不同人签名的插件：信任是**按插件 id 分别钉扎**的，用户第一次安装某个 id 时
会看到完整发布者指纹，之后只有同一 `keyId` 才能更新它。因此你不需要替别人重签，也不应该这么做。

## 本地预览

```powershell
# 在仓库根目录
python -m http.server 8000
# 然后浏览器访问 http://127.0.0.1:8000/index.json 检查内容
```

ADHook 对 `http://` 来源默认按「非安全镜像」处理，需要在添加来源时显式接受；正式分发请用 https。

## 常见问题

| 现象 | 原因 |
| --- | --- |
| `index.json 与 plugins/ 不一致` | CI 发现你改了 zip 但没提交重建后的索引 |
| `plugins/xxx.zip` 缺 json | 只复制了 zip |
| `unsigned plugin` / 验签失败 | 插件未签名或 zip 被改动 |
| ADHook 里添加来源后没有条目 | `base-url` 与实际部署地址不一致，或 `index.json` 没部署成功 |
| EdgeOne 域名访问返回 401 | 默认项目域名在中国大陆不提供稳定访问（大陆加速区只有 3 小时预览链接；非大陆加速区大陆网络 401），需要绑定已备案自定义域名 |
| 装完没效果 | 插件问题，不是商店问题：确认 LSPosed 作用域已勾选、插件功能规则已在应用详情开启，并强退重开宿主 |

## 合规提示

自建商店时请在 README/商店名称里写清维护者与来源，不要命名成官方市场误导用户；
商店不托管用户数据，也不应收集安装统计。
