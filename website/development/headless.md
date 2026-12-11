# Headless CLI 与 API

采集调度（`CollectService`）、本地检索（`Queries`）、分类器和入库逻辑都是**纯 Dart** 实现，不需要启动 Flutter 图形界面就能跑——平时排错、自动化测试或者在命令行脚本里跑采集都走这条路。

`app/lib/booksift.dart` 是对外暴露的纯 Dart 入口，里面刻意不引入任何依赖 `package:flutter` 的代码。

## 编译并自检

```powershell
cd app
& C:\flutter\bin\dart.bat build cli          # 编译 CLI，产物目录自带 sqlite3.dll
$exe = ".\build\cli\windows_x64\bundle\bin\booksift.exe"

& $exe doctor                                 # 本地环境自检（不联网）
& $exe --version                             # 查看当前 CLI 版本
```

发布前可以用根目录的 `pwsh tools/smoke_cli.ps1` 重新编译 bundle，顺便验证版本号、分类、自检、只读采集计划和网络开关控制；整个脚本自带超时保护。

开发时也能直接用 `dart run bin/booksift.dart` 跑，不过每次都会先往 **stdout** 输出一行 `Running build hooks...`，会混进 `--json` 输出里——如果需要用管道接 `jq`，建议跑编译好的 `booksift.exe`。

## 常用子命令

| 命令 | 作用 | 是否联网 |
| --- | --- | --- |
| `doctor` | 环境自检：运行环境 / sqlite3 / 数据库 / 词典 / 种子包 | 否 |
| `stats` | 统计各表行数、筛选维度计数、关注吧进度、设置和数据截至日 | 否 |
| `query <词>` | 关键词加条件搜索（≥3 字走 FTS，2 字用 LIKE）；加 `--suggest` 走书名联想 | 否 |
| `facets` | 按当前选好的年/月/旬/来源/类别返回联动计数 | 否 |
| `hot` / `random` / `timeline` | 查看热门书名、随机书荒和最新时间线 | 否 |
| `rank` | 推荐次数榜或字数榜；支持全时段、本年、本月、近 30 天 | 否 |
| `show book <gid>` | 看单本书的汇总统计和评价列表；支持筛选、排序与分页 | 否 |
| `show post <pid>` | 看帖子信息、楼层正文、图片和提到的书目 | 否 |
| `classify` | 离线运行 v3 分类器：查看判定类型、命中规则、提取书名和词典匹配 | 否 |
| `logs` | 回放或导出历史采集日志 | 否 |
| `seed` | 检查内置种子包：读取 manifest、核对文件大小和 SHA256 | 否 |
| `collect` | 增量采集；**默认只输出计划，不发请求** | 需同时传 `--net` 与环境变量 |

```powershell
& $exe --json --db <path> stats
& $exe --db <path> query 诡秘之主 --limit 5
& $exe --json --db <path> facets --year 2026 --month 10
& $exe --json --db <path> rank --kind word --window year --limit 10
& $exe --json --db <path> show book 123 --filter recommend --sort time_desc --limit 50 --offset 0
& $exe --json --db <path> show post 456
& $exe classify --title "《某某》排雷" --floor "正文…"
& $exe --json --db $HOME\Documents\app.sqlite query 无限 --limit 5 | jq '.total,.items[0].name'
```

## 输出和日志格式

- 默认输出：可读文本打印到 stdout，运行日志同样输出到 stdout；
- `--json` 模式：**结果 JSON 输出到 stdout，JSONL 运行日志输出到 stderr**；就算出错，stdout 也只会打印一个合法的 `{"error":...}` 对象，接 `| jq .` 不会乱掉；
- `logs --run <run-id>` 或 `logs --file <path>`：把 JSONL 日志里的事件逐条回放出来，支持 `--scope`、`--level`、`--event` 过滤，以及用 `--limit` 取末尾几条（传 0 返回全部），不需要指定数据库；
- `--log-dir`（默认 `logs/`，已被 gitignore）：每次运行都会写一份 `logs/<run_id>.jsonl`，一行一条记录，包含 `run/seq/ts/level/scope/event/detail/data`，`seq` 严格递增方便查漏；`run_id` 格式为 `yyyyMMdd-HHmmss-<pid>`；加 `--no-log-file` 可不落盘；
- 退出码：`0` 成功 / `1` 运行或采集失败 / `2` 参数有误 / `3` 未放行网络开关或途中切离 Wi-Fi；其中途中断网在结果里会标出 `networkGateBlocked`。采集失败会返回 `failed: true` 并以退出码 1 结束。

## 网络保护开关

只有 `collect --net` 会真的发起网络请求，而且必须**同时满足两个条件**：命令行传 `--net`，并且环境变量设置 `BOOKSIFT_NET=1`，同时还要受 `--budget` 上限约束。缺任何一个都会直接返回退出码 `3`，绝不会悄悄联网。开启「仅 Wi-Fi」时，移动端和 macOS 会查系统当前活动网络，Windows CLI 查默认路由网卡，Linux CLI 查无线默认路由；只要确认不了是 Wi-Fi 就不发请求。

## 在 Dart 代码里直接调用

```dart
import 'package:booksift/booksift.dart';   // 纯 Dart 入口，不依赖 flutter

final AppDatabase db = HeadlessEnv.openDb('path/to/app.sqlite');
final BookQueryApi api = BookQueryApi(db);
final SearchOutcome hits = await api.search(const SearchFilter(query: '无限流'));
await db.close();
```

维护这部分代码时要注意几条边界：

- `lib/booksift.dart` **绝不能导出任何直接或间接依赖 `package:flutter` 的文件**，一旦混进来，`dart run` 就会报错；
- Riverpod provider 装配独立写在 `collect_providers.dart`、`collect_repository_providers.dart`、`queries_providers.dart` 里，不放进纯 Dart 入口；
- `CollectService`、`Queries`、`CollectRepository` 这三个核心实现文件要保持纯 Dart；
- 采集时的完整逐条日志通过 `CollectService(onLog:)` 回调流出，而 UI 状态里的 `logs` 只缓存最近 200 条用来展示。

## 已知限制

- `--db` 不传时会按平台默认位置去找桌面端数据库（Windows 为 `~\Documents\app.sqlite`）；如果桌面端 App 从没启动过，需要自己显式传 `--db`；
- CLI **不负责导入种子包**（导入实现依赖 Flutter 的 `AssetBundle`），`seed` 命令只做包完整性检查；
- `show book` 会返回书本汇总、三种分类计数和评价列表，支持筛选、排序与 `--limit` / `--offset` 分页；
- 调试时千万别把 `--db` 直接指向 `work/` 下的研究库：drift 打开数据库时会跑迁移改写文件，先拷个副本再测。

更细的字段定义和边界说明可以翻 `app/HEADLESS.md`。
