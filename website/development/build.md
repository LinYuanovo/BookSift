# 从源码构建

## 环境要求

- **Flutter SDK**：≥ 3.41.9（开发与 CI 均在 3.41.9 上验证）
- **Dart SDK**：≥ 3.11.5
- **iOS 最低版本**：iOS 14.0（`file_picker` 插件要求）
- **Windows 构建**：Visual Studio 2022（勾选「使用 C++ 的桌面开发」工作负载）
- **Android 构建**：Android SDK（已验证 build-tools 35.0.0）+ JDK 21
- **iOS / macOS 构建**：macOS 主机、Xcode 与 Apple 工具链（CI 使用 `macos-14` runner）
- **Linux 构建**：Ubuntu 22.04+ 及 GTK3 / libsecret 开发依赖

## 拉取代码并运行

```powershell
git clone https://github.com/LinYuanovo/BookSift.git
cd BookSift\app

flutter pub get
flutter run -d windows            # 或者指定 Android 设备：flutter run -d <device-id>
```

drift 生成的代码（`*.g.dart`）已经提交在仓库里，拉代码后不用手动跑 `build_runner`。

## 编译发布版本

五个平台的发布文件命名规则如下。GitHub Actions 里配置了五端打包流程，其中 iOS 和 macOS 产物默认保持未签名状态。

| 平台 | 产物文件名 | Actions 状态 |
| --- | --- | --- |
| Android | `BookSift-android-v{version}.apk` | 已配置 |
| iOS | `BookSift-ios-v{version}.ipa` | 已配置（未签名，需自行签名安装） |
| Windows | `BookSift-windows-x64-v{version}.zip` | 已配置 |
| macOS | `BookSift-macos-universal-v{version}.zip` | 已配置（含 arm64 + x86_64，未签名/公证） |
| Linux | `BookSift-linux-x64-v{version}.tar.gz` | 已配置 |

```powershell
cd app

# Android
flutter build apk --release
# 输出：build/app/outputs/flutter-apk/app-release.apk

# Windows 桌面
flutter build windows --release
# 输出：build/windows/x64/runner/Release/（整个目录一起打包）
```

在 Windows 上打 Android 发布包，还可以直接用仓库里的发布脚本一次性走完环境检查、编译、apksigner 验签、权限检查，最后整理到 `dist_release/`：

```powershell
pwsh tools/make_release.ps1               # 版本号读取自 app/pubspec.yaml
pwsh tools/make_release.ps1 -SkipSeed     # 只打 APK，跳过种子包校验
pwsh tools/make_release.ps1 -Publish      # 顺便跑 gh release create 发布（需已登录 gh）
```

脚本不会自己修改版本号或创建 git tag，发布前的版本确认仍由人工把关。

CI 在打 iOS 包时会跑 `flutter build ios --release --no-codesign` 再封装 `Payload/Runner.app`；macOS 会打出 universal `.app` 再压缩成 ZIP，两类 Apple 包都不包含签名或公证。

## 跑测试

::: warning 请勿直接裸跑 flutter test
本项目的 widget 测试运行在 `FakeAsync` 假时钟环境下，测试里如果碰了 `dart:io`、Isolate、平台通道或真实数据库，测试不会报错退出而是会**一直卡死**（Flutter 自带的超时也挂在假时钟上，不会触发）。

请统一通过仓库里的看门狗脚本跑测试：

```powershell
pwsh tools/run_tests_safe.ps1
```

脚本会在真实时间超时后强杀整个进程树并清理残留进程。需要真实 IO 的测试请写成普通 `test()`，具体写法见 `app/test/TESTING.md`。
:::

## 目录结构

```
booksift/
├── app/                          # Flutter 工程（android / ios / macos / windows / linux）
│   ├── bin/booksift.dart         # headless CLI 入口
│   ├── lib/
│   │   ├── booksift.dart         # 纯 Dart 导出入口（不依赖 flutter）
│   │   ├── headless/             # 命令行适配层：logs / env / query / collect / seed
│   │   ├── classify/             # v3 分类器（R1–R8 规则 + 书名词典）
│   │   ├── collector/            # 采集调度、限速、protobuf 协议与入库
│   │   ├── data/                 # drift 数据库、查询、种子导入与存量维护
│   │   ├── features/             # 各个功能页面：home / search / content / collect / rank / export / share / profile
│   │   ├── core/                 # 字体、图标、更新检查、外链跳转与窗口尺寸
│   │   └── theme/                # 主题色、字体、间距、圆角与动效配置
│   ├── assets/                   # 种子包 / SVG 图标 / 书名词典
│   ├── tool/                     # 冒烟检查与种子生成小工具
│   └── test/                     # 测试代码（TESTING.md 记有测试规范）
├── tools/                        # 测试看门狗与打包发布脚本
└── website/                      # 本站（VitePress）
```

## 技术栈

| 技术 | 版本 | 用途 |
| --- | --- | --- |
| [Flutter](https://flutter.dev) | 3.41.9 | 跨平台界面框架 |
| [Dart](https://dart.dev) | 3.11.5 | 开发语言 |
| [Riverpod](https://riverpod.dev) | ^2.6.1 | 状态管理 |
| [drift](https://drift.simonbinder.eu/) + sqlite3 | 2.34.x | 本地数据库与 FTS5 全文检索 |
| [go_router](https://pub.dev/packages/go_router) | ^17.5.0 | 页面路由与转场动画 |
| [dio](https://pub.dev/packages/dio) | ^5.11.1 | 网络请求（采集 / 在线搜索 / 检查更新） |
| [protobuf](https://pub.dev/packages/protobuf) | ^6.1.0 | 贴吧客户端协议编解码 |
| [flutter_svg](https://pub.dev/packages/flutter_svg) | ^2.2.0 | 全部内联 SVG 图标 |
| [share_plus](https://pub.dev/packages/share_plus) | ^13.3.1 | 分享图片与导出文件的系统面板 |

## 仓库内的开发文档

- `app/HEADLESS.md` —— Headless CLI 与纯 Dart API 的字段格式和设计说明
- `app/test/TESTING.md` —— 测试环境约束（FakeAsync 卡死原因与写法）
