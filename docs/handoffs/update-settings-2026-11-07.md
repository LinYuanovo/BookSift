# 更新体验与设置导航交接

日期：2026-11-07（Asia/Shanghai）

## 当前进度

独立分支 `codex/update-settings`；四项需求、回归验证、原生 Android 验证和临时产物清理均已完成。仅本地提交，未推送、未合并、未发布。

工作树：`/home/dev/.codex/worktrees/booksift-update-settings/BookSift`。原工作区 `/home/dev/code/BookSift` 保持干净，`main` 仍为 `c90ded8`。

计划：`docs/plans/update-settings-2026-11-07.md`。

## 范围与约束

- 完成更新说明精简与下载进度定位、自动检查频率、新下载链接、设置返回主页四项需求。
- 较完整改动尽早本地提交；未经后续明确授权不推送、不合并、不发布。
- 保留现有用户数据与其他工作树；使用隔离的测试数据。
- 提交前排查凭据、Cookie、登录状态、截图与临时测试产物。

## 实施与验证记录

- `f7d57d9`：计划与交接文档。
- `a46860b`：更新正文转易读文本、滚动定位进度、夸克入口及回归；46 passed / 1 skipped（可选截图）。
- `ff854b4`：自动检查频率、成功时间持久化、全局更新弹窗及用户文档。
- `fa52b5e`：设置页手机路由和系统返回回主页；390/800/1440 宽度、我的入口、直达设置、子页面与弹窗返回优先级共 9 项导航测试通过。
- `b336646`：Android HTTPS 查询权限、清除过期自动提示、使用项目 SVG 图标、补充关闭/已最新/失败及检查中关闭的回归用例。
- 自动更新默认每天；周期为 24 小时 / 7 天 / 30 天，保存最近成功检查时间。失败不持久化周期；同会话自动重试冷却 5 分钟。手动与自动检查共享进行中的请求，弹窗按根导航器去重。
- 更新模块非 UI 测试 62 项通过，更新 UI 测试 19 项通过 / 1 项可选截图跳过。首次运行在模拟器并行启动后内存压力过高中断；关闭模拟器重跑通过，后续设备验证与测试构建串行进行。
- Context7 已通过代理查询 Flutter Navigator 文档；使用现有 Android SDK 35 x86_64 镜像与 KVM 创建独立临时 AVD，无需安装新的系统工具。
- 全量首次运行 1117 passed / 14 skipped / 1 failed，失败是本次频率选项使用 Material Icon 违反仓库图标约束；已替换成 AppIcon，图标与更新 UI 21 passed / 1 skipped。第二次全量因并发任务内存压力触发 360 秒看门狗；后续降低并发重验。
- 最终 `flutter analyze --no-pub`：No issues found；修改文件格式检查、`git diff --check` 通过。
- Android HTTPS 外链查询已补充到 Manifest，兼容 `url_launcher` 的 `canLaunchUrl` 检查。
- Android 15 / API 35 / x86_64 原生 Debug 验证通过：启动自动弹窗、只显示具体更新内容、长说明开始下载后进度可见、取消下载、夸克 URL 传参、频率保存、真实 SQLite 文件关闭重开后恢复每周、未到期/关闭自动检查无请求。ADB 实际发送两次 KEYCODE_BACK，分别关闭频率弹窗和返回主页；截图已人工检查。
- 原生测试使用生产 BookSiftApp / 路由 / 更新控制器 / 设置 UI，但注入模拟发布响应、模拟下载进度及外链端口，书库使用内存替身。SQLite 设置存储和 Android 返回事件为真实链路；没有把这些结果当成真实 GitHub 下载、安装器或夸克网页可达性的验证。
- 原生首次返回测试被模拟器 System UI ANR 弹窗拦截；清除该系统弹窗后重跑完整用例通过（18 秒，退出码 0）。模拟器会把低内存参数自动提升至 2560 MB，后续已关闭模拟器再串行跑全量测试。
- 最终全量命令：`FLUTTER_BIN=/home/dev/sdks/flutter/bin/flutter TEST_TIMEOUT_SECONDS=600 bash tools/run_tests_safe.sh --no-pub --concurrency=1`，1122 passed / 14 skipped，约 6 分 31 秒。跳过项是既有可选截图、性能与环境相关测试；没有失败。

## 清理记录

- 已删除临时原生测试 `update_settings_probe_test.dart`、驱动脚本、ADB 协调脚本、截图、测试日志、测试 APK、临时 AVD 与其中全部数据。
- 已清理本工作树的 `app/build`、`.dart_tool`、Gradle 缓存、本地 SDK 配置、Flutter 自动生成的忽略文件，以及确认属于本工作树的失败测试临时目录；未清理其他任务的缓存、进程或文件。
- 保留已存在测试文件中的必要回归用例，未留新增临时测试文件。
- 提交前检查新增内容与文件清单，未引入测试账号、密码、Cookie、登录状态或私钥。
- 分支和工作树保留，方便后续审阅或合并。重新运行 Flutter 命令前需执行 `flutter pub get` 还原已清理的生成文件。
