# 下载与安装

**扫书汇（BookSift）** 是专门给网文读者做的离线扫书工具。它把百度贴吧里分散的「扫书帖」整理进软件里，装好就能按书名、推书人、年份和贴吧翻看，也可以随时自己抓最新帖子。

它不是拍照扫描软件，也不用登录贴吧账号——默认完全匿名使用。

## 需要什么环境

::: details 普通用户（直接装安装包）
- **Android**：Android 7.0 及以上
- **Windows**：Windows 10 / 11（64 位）
- **存储空间**：安装包大约 125 MB（Android）/ 78 MB（Windows），第一次打开导入内置书库后还会多占约 60 MB 空间
- **网络**：安装和第一次导入书库都**不需要联网**，书库已经打包在软件里了
:::

::: details 开发者（自己编译源码）
- **Flutter SDK**：≥ 3.41.9（当前基于 3.41.9 验证）
- **Dart SDK**：≥ 3.11.5
- **电脑配置**：建议 8GB 以上内存，预留 2GB 以上硬盘空间
- **Windows 编译** 还需要安装 Visual Studio 2022（勾选「使用 C++ 的桌面开发」）

具体步骤看[从源码构建](/development/build)。
:::

## 下载安装包

到 [Releases 页面](https://github.com/LinYuanovo/BookSift/releases) 下载对应系统的安装包：

| 平台 | 文件 | 说明 |
| --- | --- | --- |
| Android | [`BookSift-android-v{{version}}.apk`](https://github.com/LinYuanovo/BookSift/releases/download/v{{version}}/BookSift-android-v{{version}}.apk) | 直接安装即可，不需要应用商店 |
| Windows | [`BookSift-windows-x64-v{{version}}.zip`](https://github.com/LinYuanovo/BookSift/releases/download/v{{version}}/BookSift-windows-x64-v{{version}}.zip) | 解压后直接运行，不用走安装向导 |
| 校验清单 | `version.json` | 汇总所有安装包的 SHA-256 校验值，用来核对有没有下坏 |

::: tip 装之前建议核对一下文件
```powershell
certutil -hashfile .\BookSift-android-v{{version}}.apk SHA256
```
把算出来的值和 `version.json` 里的 `app.apk_sha256` 对上再安装，更安心；Android 分架构包的校验值在 `app.android_apks` 里，其他平台看对应的 `*_sha256` 字段。
:::

## Android 怎么装

1. 把 `.apk` 文件传到手机上（微信、QQ、数据线或网盘都行）；
2. 点击安装，如果系统弹窗提示「禁止安装未知来源应用」，允许当前的文件管理器或浏览器安装；
3. 如果手机安全扫描提示有风险，一般是因为没上架国内应用商店造成的误报，确认无误后放行即可。

另外，完整发布流程也会生成 Linux、macOS 和未签名的 iOS 包，但苹果端需要用自己的证书签名后才能安装，详细情况见[常见问题](/faq)。

## Windows 怎么装

1. 把整个 `.zip` 压缩包**完整解压**到一个文件夹里（千万别只把 `booksift.exe` 拖出来，旁边的 `data/` 和 `*.dll` 都是运行必需的文件）；
2. 双击 `booksift.exe` 启动，第一次打开会花十几秒解压内置书库，稍等一下就行；
3. 如果 Windows 弹出「未知发布者」提醒，点「更多信息 → 仍要运行」。

## 第一次打开：导入内置书库

第一次打开时，App 会先让你选要不要建立全文索引，然后按下面三步做好准备（首页上方会有进度条）：

1. **校验**内置数据包有没有损坏；
2. **解压并导入**基础书库到本地（共 5 万多条书目）；
3. **建立全文索引**（如果选了「暂不建立」就会跳过这一步，之后随时能在「设置 → 数据与存储」里补建）。

导入动作只在**内置数据包有新版本**时才会再跑一次，平时打开不会重复执行，也不会覆盖你自己的收藏、书签、搜索记录或自采数据。

数据来源说明、贴吧接口风险和隐私政策都在软件的「我的 → 设置 → 关于与合规」里，也可以先看[数据来源与隐私](/guide/data)。

## 界面概览

软件底部有四个主要页面：

| 页面 | 用来做什么 |
| --- | --- |
| **首页** | 按日期看最新扫书帖，进入热门榜和随机书荒 |
| **搜索** | 搜书名/作者/正文，按多个条件筛选，或切到贴吧在线搜 |
| **采集** | 管理关注的贴吧，手动抓新帖，查看进度和日志 |
| **我的** | 看自己的书签、收藏、搜索历史，调整外观与设置 |

![首页](/shots/01-home.png){.shot-phone}

## 你的数据存在哪

- **Windows**：`%USERPROFILE%\Documents\app.sqlite`
- **Android**：应用私有数据目录下的 `app.sqlite`（卸载软件时会一并删掉）

内置书库、你自己采集的新帖、收藏、书签和搜索记录都存在这个数据库里；看帖缓存的图片在单独的缓存目录里，随时可以清。以后升级版本（覆盖安装 APK 或替换 Windows 程序文件）不会影响你存好的数据。

## 接下来去哪看

- [首页、榜单与随机书荒](/guide/browse) —— 先随便逛逛
- [搜索与筛选](/guide/search) —— 最快找到想看的那本书
- [自己采集新帖](/guide/collect) —— 补充历史存档之后的新帖子
