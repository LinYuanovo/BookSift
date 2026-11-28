<h1 align="center">扫书汇</h1>

<p align="center">
  <b>BookSift</b>
</p>

<p align="center">
  <nobr>
    <img src="https://img.shields.io/badge/Flutter-3.41+-02569B?style=flat-square&logo=flutter" alt="Flutter">
    <img src="https://img.shields.io/badge/Dart-3.11+-0175C2?style=flat-square&logo=dart" alt="Dart">
    <img src="https://img.shields.io/badge/Platform-Android%20%7C%20iOS%20%7C%20Windows%20%7C%20macOS%20%7C%20Linux-3DDC84?style=flat-square&logo=android" alt="Platform">
    <img src="https://img.shields.io/github/v/release/LinYuanovo/BookSift?style=flat-square&label=Version&color=D97757" alt="Version">
    <img src="https://img.shields.io/github/actions/workflow/status/LinYuanovo/BookSift/build-release.yml?style=flat-square&label=Build" alt="Build">
  </nobr>
</p>

> 把百度贴吧里的「扫书帖」整理成可离线翻看的本地书库，装上就能直接搜书、看推荐与排雷，也能按需抓新帖。

## 主要功能

- **离线搜书逛书**：可以按书名、作者、正文、年份、贴吧和类型查找，同一本书在不同帖子里的评价会自动聚到一起；还有热门榜和「随机书荒」帮你找书看。
- **还原看帖与整理**：保留帖子排版、图片和楼层目录，支持书签（记住看到哪一楼）、收藏、搜索记录、恢复上次阅读位置和导出 Markdown/TXT 书单，也能直接跳转回贴吧原帖。
- **导入与编辑扫书**：支持输入公开网页链接、粘贴正文或导入 TXT / Markdown / HTML / DOCX，自动识别书名和小说作者；所有本地帖子都可以继续修改和校对，保存后同步更新搜索与书本详情（见[导入说明](docs-content/import-reviews.md)）。
- **自动分出推荐与排雷**：本地离线识别帖子是在推书、排雷还是求书，列表色条、筛选条件和书本详情里的红绿统计保持一致。
- **自己采新帖**：安装包自带整理好的基础书库，装好就能用；想看近期新帖可以在「采集」页按吧增量更新，中途取消也不会弄乱或重复。
- **全部存在本地**：没有后台服务器，书库和个人记录都留在你自己的设备上；默认不用登录，只有想提高每天的采集上限时才需要自己选择填入 BDUSS。

## 界面预览

### 首页与榜单

<p align="center">
  <img src="website/public/shots/01-home.png" width="240" alt="首页时间线">
  <img src="website/public/shots/06-rank.png" width="240" alt="热门榜">
</p>

### 搜索与阅读

<p align="center">
  <img src="website/public/shots/02-search.png" width="240" alt="搜索台">
  <img src="website/public/shots/03-post.png" width="240" alt="帖子详情">
  <img src="website/public/shots/04-toc.png" width="240" alt="楼层目录">
</p>

### 采集与设置

<p align="center">
  <img src="website/public/shots/05-collect.png" width="240" alt="采集中心">
  <img src="website/public/shots/07-settings.png" width="240" alt="设置">
</p>

### 宽屏布局

<p align="center">
  <img src="website/public/shots/08-wide-home.png" width="380" alt="宽屏双栏">
  <img src="website/public/shots/09-wide-search.png" width="380" alt="宽屏搜索结果">
</p>

## 安装与使用

### 下载安装包

去 [Releases 页面](https://github.com/LinYuanovo/BookSift/releases) 下载对应系统的包：

| 平台 | 文件 | 说明 |
| --- | --- | --- |
| Android | [`BookSift-android-v{{version}}.apk`](https://github.com/LinYuanovo/BookSift/releases/download/v{{version}}/BookSift-android-v{{version}}.apk) | Android 7.0 及以上，安装时允许安装未知应用 |
| iOS | [`BookSift-ios-v{{version}}.ipa`](https://github.com/LinYuanovo/BookSift/releases/download/v{{version}}/BookSift-ios-v{{version}}.ipa) | 未签名安装包，需要用自己的苹果证书签名后再装 |
| Windows | [`BookSift-windows-x64-v{{version}}.zip`](https://github.com/LinYuanovo/BookSift/releases/download/v{{version}}/BookSift-windows-x64-v{{version}}.zip) | Windows 10/11，整个压缩包解压后再运行 `booksift.exe` |
| macOS | [`BookSift-macos-universal-v{{version}}.zip`](https://github.com/LinYuanovo/BookSift/releases/download/v{{version}}/BookSift-macos-universal-v{{version}}.zip) | 兼容 Apple Silicon 和 Intel，未签名包打开时可能被系统拦截 |
| Linux | [`BookSift-linux-x64-v{{version}}.tar.gz`](https://github.com/LinYuanovo/BookSift/releases/download/v{{version}}/BookSift-linux-x64-v{{version}}.tar.gz) | Ubuntu 22.04 及以上，需要 GTK3 与 libsecret |

每次发布不一定同时提供所有平台的包。所有文件的 SHA-256 校验值都统一放在 `version.json` 里，下载后建议用 `certutil -hashfile <文件> SHA256` 核对一下。

应用内检查更新和下载机制可以看[版本更新与数据包](website/guide/update.md)。

第一次打开软件时，会先问你是否建立全文索引，接着自动校验并导入内置书库（全程不需要联网）。以后覆盖安装或更新书库，都不会覆盖掉你的收藏、书签、搜索历史或自己采的数据。

### 使用教程

- [在线文档站](https://linyuanovo.github.io/BookSift/)
- [常见问题](https://linyuanovo.github.io/BookSift/faq)
- [自己采集新帖](https://linyuanovo.github.io/BookSift/guide/collect)
- [数据来源与隐私](https://linyuanovo.github.io/BookSift/guide/data)

底部有四个常用页面：**首页**、**搜索**、**采集**、**我的**。具体怎么用、数据存在哪、BDUSS 怎么填，都在文档站里写清楚了。

## 开发者说明

<details>
<summary>从源码构建</summary>

需要 Flutter SDK ≥ 3.41.9、Dart SDK ≥ 3.11.5。Windows 桌面构建需要 Windows 10/11；Linux 桌面构建需要 Ubuntu 22.04+ 及 GTK3 / libsecret。

```powershell
git clone https://github.com/LinYuanovo/BookSift.git
cd BookSift\app

flutter pub get
flutter run -d windows            # 开发调试
flutter build apk --release       # → build/app/outputs/flutter-apk/app-release.apk
flutter build windows --release   # → build/windows/x64/runner/Release/
flutter build linux --release     # → build/linux/x64/release/bundle/
```

drift 的生成代码（`*.g.dart`）已经提交在仓库里，拉下来后不用再跑 `build_runner`。

Android 侧可以用仓库里的脚本一键完成预检、构建、验签、权限检查和打包到 `dist_release/`：

```powershell
pwsh tools/make_release.ps1        # 版本号取自 app/pubspec.yaml；加 -Publish 会执行 gh release create
```

Linux 桌面包（Ubuntu）可以用 bash 脚本一键完成构建与打包，产物落在 `dist_release/`：

```bash
tools/make_release_linux.sh        # 版本号取自 app/pubspec.yaml；产物为 BookSift-linux-x64-v<版本>.tar.gz
```

Linux 构建环境（Ubuntu 22.04+/24.04 实测）：

```bash
sudo apt-get install -y clang cmake ninja-build pkg-config lld binutils \
  libgtk-3-dev libsecret-1-dev liblzma-dev libstdc++-12-dev
# Flutter SDK 3.41.9：把 flutter_linux_3.41.9-stable.tar.xz 解压到 /opt/flutter 即可
```

`sqlite3` 的原生构建钩子会从 GitHub Releases 下载预编译 `libsqlite3.x64.linux.so`。如果机器无法直连 GitHub，需要提前把这个文件放到 `app/.dart_tool/hooks_runner/shared/sqlite3/build/download-b1772918/libsqlite3.so`。

跑测试请**不要直接运行** `flutter test`，统一用带超时的包装脚本（防止 FakeAsync 下的真实 IO 挂死）：

```powershell
pwsh tools/run_tests_safe.ps1
```

推送和 `app/pubspec.yaml` 一致的 tag 会触发 GitHub Actions 自动构建发布：

```powershell
git tag v{{version}}
git push origin v{{version}}
```

</details>

<details>
<summary>Headless CLI / API</summary>

采集、分类、搜索和入库逻辑都是纯 Dart 实现，不启动 Flutter 界面也能直接跑。完整接口说明见 [`app/HEADLESS.md`](app/HEADLESS.md)，常见用法见[文档站](https://linyuanovo.github.io/BookSift/development/headless)。

```powershell
pwsh tools/smoke_cli.ps1                    # 构建并检查 CLI bundle
cd app
& C:\flutter\bin\dart.bat build cli          # 编译 CLI，bundle 自带 sqlite3.dll
$exe = ".\build\cli\windows_x64\bundle\bin\booksift.exe"

& $exe doctor                                 # 环境检查（不联网）
& $exe --version                             # 查看 CLI 版本
& $exe --json --db <path> stats               # 结果 JSON 输出到 stdout，日志 JSONL 输出到 stderr
& $exe --db <path> query 诡秘之主 --limit 5
& $exe --json --db <path> facets --year 2026 --month 10
& $exe --json --db <path> hot --limit 10
& $exe --json --db <path> random --count 5
& $exe --json --db <path> timeline --limit 20
& $exe --json --db <path> rank --kind word --window year --limit 10
& $exe --json --db <path> show book 123
& $exe --json --db <path> show book 123 --filter recommend --sort time_desc --limit 50 --offset 0
& $exe --json --db <path> show post 456
& $exe --json --no-log-file logs --file .\logs\<run-id>.jsonl --level warn
& $exe classify --title "《某某》排雷" --floor "正文…"
& $exe --db <path> collect                    # 默认只输出采集计划，不发网络请求
```

| 要点 | 说明 |
| --- | --- |
| 子命令 | `doctor` / `stats` / `query` / `facets` / `hot` / `random` / `timeline` / `rank` / `show book|post` / `classify` / `logs` / `seed` / `collect` |
| 日志 | 每次运行写入 `app/logs/<run_id>.jsonl`；用 `logs --run <id>` 或 `logs --file <path>` 回放事件；加 `--no-log-file` 可关闭 |
| `--json` | 成功结果或 `{"error":...}` 输出到 stdout，JSONL 诊断日志输出到 stderr，方便直接接 `jq` |
| 退出码 | `0` 成功 / `1` 运行或采集失败 / `2` 参数错误 / `3` 未放行网络开关或途中切离 Wi-Fi |
| 网络 | 只有 `collect --net` 会发真实请求，需同时设置 `BOOKSIFT_NET=1`，并受 `--budget` 上限约束 |

```dart
import 'package:booksift/booksift.dart';   // 纯 Dart 入口，不依赖 flutter

final AppDatabase db = HeadlessEnv.openDb('path/to/app.sqlite');
final BookQueryApi api = BookQueryApi(db);
final SearchOutcome hits = await api.search(const SearchFilter(query: '无限流'));
await db.close();
```

</details>

<details>
<summary>技术栈与目录结构</summary>

基于 [Flutter](https://flutter.dev)、[Dart](https://dart.dev)、[Riverpod](https://riverpod.dev)、[drift](https://drift.simonbinder.eu/) + sqlite3、[go_router](https://pub.dev/packages/go_router)、[dio](https://pub.dev/packages/dio)、[protobuf](https://pub.dev/packages/protobuf)、[flutter_svg](https://pub.dev/packages/flutter_svg) 和 [share_plus](https://pub.dev/packages/share_plus) 构建。

```
booksift/
├── app/                          # Flutter 工程（android / ios / macos / windows / linux）
│   ├── bin/booksift.dart         # headless CLI 入口
│   ├── lib/
│   │   ├── booksift.dart         # 纯 Dart 入口（不导出任何依赖 flutter 的代码）
│   │   ├── headless/             # 命令行适配层：logs / env / query / collect / seed
│   │   ├── classify/             # v3 分类器（R1–R8 规则 + 书名词典）
│   │   ├── collector/            # 采集调度、限速控制、protobuf 协议与入库
│   │   ├── data/                 # drift 数据库、查询、种子导入与存量维护
│   │   ├── features/             # 各页面：home / search / content / collect / rank / export / share / profile
│   │   ├── core/                 # 字体、图标、更新检查、外链跳转、窗口尺寸
│   │   └── theme/                # 颜色、字体、间距、圆角与动效配置
│   ├── assets/                   # 内置种子包 / SVG 图标 / 书名词典
│   ├── tool/                     # 开发辅助脚本
│   └── test/                     # 测试套件（TESTING.md 记有测试规范）
├── tools/                        # 测试看门狗（run_tests_safe.ps1）与发布脚本
└── website/                      # VitePress 文档站（自动部署到 GitHub Pages）
```

</details>

<details>
<summary>本地预览文档站</summary>

```powershell
cd website
npm install
npm run docs:dev       # http://localhost:5173/BookSift/
npm run docs:build     # 产物输出到 .vitepress/dist
```

</details>

## 数据与开源协议

- 内置数据来自百度贴吧公开的扫书相关帖子，应用只做本地整理与检索；帖子内容的版权归原作者和发帖人所有。
- 采集和贴吧在线搜索使用的是非公开逆向接口，随时可能变更或失效，请低频按需使用，风险自行承担。
- 默认完全匿名，不上传任何本地数据；BDUSS 仅保存在设备本地的系统加密存储中，不进数据库、不写日志、不外传。
- 本项目采用 [GNU Affero General Public License v3.0](https://www.gnu.org/licenses/agpl-3.0.html)。
- 贴吧接口的 protobuf 定义和协议行为参考了 [aiotieba](https://github.com/lumina37/aiotieba)。
