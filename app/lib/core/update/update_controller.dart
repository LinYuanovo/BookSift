library;

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../data/db/app_database.dart';
import '../../data/repo/database_provider.dart';
import 'update_frequency.dart';
import 'update_service.dart';

/// 备源 URL 的 settings 表键（任务约定：放本文件，不动 core/constants.dart）。
const String kUpdateFallbackUrlKey = 'update_fallback_url';
const String kUpdateCheckFrequencyKey = 'update_check_frequency';
const String kUpdateLastCheckKey = 'update_last_successful_check';

final Provider<DateTime Function()> updateClockProvider =
    Provider<DateTime Function()>((Ref ref) => DateTime.now);

/// GitHub 主源 `{owner}/{repo}`（§10.1：公开发布仓库，匿名访问）。
/// 现状：`LinYuanovo/BookSift` 即本项目公开发布仓库，Releases 为正式分发源。
const String kUpdateGithubOwner = 'LinYuanovo';
const String kUpdateGithubRepo = 'BookSift';

/// 启动静默检查延迟（§10.1「启动后 5s」；widget 测试 override 为零避免 pending timer）。
final Provider<Duration> updateStartupDelayProvider = Provider<Duration>(
  (Ref ref) => const Duration(seconds: 5),
);

/// 更新检查专用 dio（8s 连接/读取超时；无任何鉴权拦截器——免 token 铁律 §10.1）。
final Provider<Dio> updateDioProvider = Provider<Dio>((Ref ref) {
  final Dio dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 8),
      followRedirects: true,
    ),
  );
  ref.onDispose(dio.close);
  return dio;
});

/// settings 表 KV 端口（与 core/fonts/font_ports.dart 的 FontSettingsStore 同构；
/// 独立声明保持 update 目录零反向依赖，便于注入内存 fake）。
abstract interface class UpdateSettingsStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

/// drift settings 表实现（只 import lib/data，不修改）。
final class DriftUpdateSettingsStore implements UpdateSettingsStore {
  DriftUpdateSettingsStore(this._db);

  final AppDatabase _db;

  @override
  Future<String?> read(String key) async {
    final Setting? row = await (_db.select(
      _db.settings,
    )..where((Settings t) => t.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  @override
  Future<void> write(String key, String value) => _db
      .into(_db.settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));
}

final Provider<UpdateSettingsStore> updateSettingsStoreProvider =
    Provider<UpdateSettingsStore>(
      (Ref ref) => DriftUpdateSettingsStore(ref.watch(appDatabaseProvider)),
    );

final FutureProvider<UpdateCheckFrequency> updateCheckFrequencyProvider =
    FutureProvider<UpdateCheckFrequency>((Ref ref) async {
      final String? value = await ref
          .watch(updateSettingsStoreProvider)
          .read(kUpdateCheckFrequencyKey);
      return UpdateCheckFrequency.parse(value);
    });

/// 备源 URL（'' = 出厂缺省未配置 → 单主源）。
/// 读取失败（widget 测试的 appDatabaseProvider 哨兵 / 首启竞态）回落 ''，不阻断 UI
/// ——与 collectSettingsProvider 同口径。
final FutureProvider<String> updateFallbackUrlProvider = FutureProvider<String>(
  (Ref ref) async {
    try {
      final String? value = await ref
          .watch(updateSettingsStoreProvider)
          .read(kUpdateFallbackUrlKey);
      return (value ?? '').trim();
    } catch (_) {
      return '';
    }
  },
);

/// 本地版本（package_info_plus 平台通道）。异常/测试环境回落 [LocalVersion.unknown]
/// → 检查永不判新（静默），UI 显示「版本未知」。
final FutureProvider<LocalVersion> localVersionProvider =
    FutureProvider<LocalVersion>((Ref ref) async {
      try {
        final PackageInfo info = await PackageInfo.fromPlatform();
        return LocalVersion(
          version: info.version,
          buildNumber: int.tryParse(info.buildNumber),
        );
      } catch (_) {
        return LocalVersion.unknown;
      }
    });

/// UI 五态（service 三态 [UpdateOutcome] + idle/checking 两个 UI 前置态）。
enum UpdateStatus { idle, checking, updateAvailable, upToDate, failed }

/// 检查状态快照（设置页「关于」区三态文案 + 更新卡片消费）。
final class UpdateCheckState {
  const UpdateCheckState.idle()
    : status = UpdateStatus.idle,
      result = null,
      automatic = false;
  const UpdateCheckState.checking()
    : status = UpdateStatus.checking,
      result = null,
      automatic = false;

  factory UpdateCheckState.done(
    UpdateCheckResult result, {
    bool automatic = false,
  }) => UpdateCheckState._(
    switch (result.outcome) {
      UpdateOutcome.updateAvailable => UpdateStatus.updateAvailable,
      UpdateOutcome.upToDate => UpdateStatus.upToDate,
      UpdateOutcome.failed => UpdateStatus.failed,
    },
    result,
    automatic,
  );

  const UpdateCheckState._(this.status, this.result, this.automatic);

  final UpdateStatus status;
  final UpdateCheckResult? result;
  final bool automatic;

  UpdateInfo? get info => result?.info;
}

/// 更新检查控制器：启动静默（幂等调度）/ 关于页手动 / 状态发布。
///
/// build() 无副作用（不自行起 Timer）——只有 app.dart 接线调用
/// [ensureStartupCheckScheduled] 才调度，既有 widget 测试渲染设置页不会
/// 产生 pending timer（TESTING.md §1）。
class UpdateController extends Notifier<UpdateCheckState> {
  Timer? _startupTimer;
  bool _startupScheduled = false;
  bool _disposed = false;
  bool _checkedThisSession = false;
  bool _manualRequested = false;
  Future<UpdateCheckResult>? _activeCheck;
  Future<void>? _automaticCheck;
  DateTime? _lastAutomaticAttempt;

  @override
  UpdateCheckState build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _startupTimer?.cancel();
    });
    return const UpdateCheckState.idle();
  }

  /// 启动静默检查调度（§10.1 启动后 5s；app.dart 首帧回调调用一次）。
  /// 幂等：已调度/已检查后重复调用 no-op；provider 释放时 Timer 一并取消。
  void ensureStartupCheckScheduled() {
    if (_startupScheduled || _disposed) return;
    _startupScheduled = true;
    _startupTimer = Timer(ref.read(updateStartupDelayProvider), () {
      if (_disposed) return;
      unawaited(checkAutomatically(atStartup: true));
    });
  }

  Future<void> checkAutomatically({bool atStartup = false}) {
    if (_disposed) return Future<void>.value();
    final Future<void>? active = _automaticCheck;
    if (active != null) {
      if (!atStartup) return active;
      return active.then((_) => checkAutomatically(atStartup: true));
    }
    return _automaticCheck = _checkIfDue(atStartup: atStartup).whenComplete(() {
      _automaticCheck = null;
    });
  }

  Future<void> _checkIfDue({required bool atStartup}) async {
    try {
      if (atStartup && _checkedThisSession) return;
      final UpdateCheckFrequency frequency = await ref.read(
        updateCheckFrequencyProvider.future,
      );
      if (_disposed || frequency == UpdateCheckFrequency.disabled) return;
      final UpdateSettingsStore store = ref.read(updateSettingsStoreProvider);
      final String? saved = await store.read(kUpdateLastCheckKey);
      if (_disposed) return;
      final DateTime now = ref.read(updateClockProvider)();
      final DateTime? lastCheck = DateTime.tryParse(saved ?? '');
      if (!frequency.isDue(now, lastCheck, atStartup: atStartup)) return;
      final DateTime? lastAttempt = _lastAutomaticAttempt;
      if (lastAttempt != null &&
          !lastAttempt.isAfter(now) &&
          now.difference(lastAttempt) < const Duration(minutes: 5)) {
        return;
      }
      if (atStartup && _checkedThisSession && _activeCheck == null) return;
      _lastAutomaticAttempt = now;
      await _check(automatic: true);
    } on Object {
      return;
    }
  }

  /// 手动检查（设置页「关于」区）：置 checking → 结果态；返回结果供 UI 分流
  /// （更新卡片 / SnackBar 三态文案）。
  Future<UpdateCheckResult> manualCheck() async {
    state = const UpdateCheckState.checking();
    return _check(automatic: false);
  }

  Future<UpdateCheckResult> _check({required bool automatic}) {
    if (!automatic) _manualRequested = true;
    final Future<UpdateCheckResult>? active = _activeCheck;
    if (active != null) return active;
    _manualRequested = !automatic;
    _checkedThisSession = true;
    return _activeCheck = _performCheck(automatic: automatic).whenComplete(() {
      _activeCheck = null;
    });
  }

  Future<UpdateCheckResult> _performCheck({required bool automatic}) async {
    final UpdateCheckResult result = await _run();
    if (_disposed) return result;
    if (result.outcome != UpdateOutcome.failed) {
      try {
        await ref
            .read(updateSettingsStoreProvider)
            .write(
              kUpdateLastCheckKey,
              ref.read(updateClockProvider)().toUtc().toIso8601String(),
            );
      } on Object {
        if (_disposed) return result;
      }
    }
    if (_disposed) return result;
    bool promptAutomatically = automatic && !_manualRequested;
    if (promptAutomatically) {
      try {
        promptAutomatically =
            await ref.read(updateCheckFrequencyProvider.future) !=
            UpdateCheckFrequency.disabled;
      } on Object {
        promptAutomatically = false;
      }
    }
    if (!_disposed) {
      state = UpdateCheckState.done(
        result,
        automatic: promptAutomatically && !_manualRequested,
      );
    }
    return result;
  }

  Future<UpdateCheckResult> _run() async {
    try {
      final Dio dio = ref.read(updateDioProvider);
      final LocalVersion local = await ref.read(localVersionProvider.future);
      final String fallbackUrl = await ref.read(
        updateFallbackUrlProvider.future,
      );
      return await UpdateChecker(
        primary: GithubReleaseSource(
          owner: kUpdateGithubOwner,
          repo: kUpdateGithubRepo,
          dio: dio,
        ),
        // 备源 URL 未配置（出厂缺省）→ 单主源；配置后主源任何失败自动切换。
        fallback: fallbackUrl.isEmpty
            ? null
            : StaticJsonSource(url: fallbackUrl, dio: dio),
        local: local,
      ).check();
    } on Object catch (e) {
      // 兜底：源层之外的装配/设置读取异常也收敛为 failed（静默口径，绝不向启动路径抛）。
      return UpdateCheckResult.failed(
        primaryFailure: toUpdateFetchException(e),
      );
    }
  }
}

final NotifierProvider<UpdateController, UpdateCheckState>
updateControllerProvider = NotifierProvider<UpdateController, UpdateCheckState>(
  UpdateController.new,
);

final Provider<UpdateInfo?> updateAvailableProvider = Provider<UpdateInfo?>((
  Ref ref,
) {
  final UpdateCheckState state = ref.watch(updateControllerProvider);
  return state.status == UpdateStatus.updateAvailable ? state.info : null;
});

/// 备源 URL 写入（设置页消费；写 settings 表 → invalidate 读取侧）。
class UpdateSettingsController {
  const UpdateSettingsController(this._ref);

  final Ref _ref;

  Future<void> setCheckFrequency(UpdateCheckFrequency frequency) async {
    await _ref
        .read(updateSettingsStoreProvider)
        .write(kUpdateCheckFrequencyKey, frequency.name);
    _ref.invalidate(updateCheckFrequencyProvider);
  }

  /// url.trim()；空串 = 恢复出厂缺省（未配置）。
  Future<void> setFallbackUrl(String url) async {
    await _ref
        .read(updateSettingsStoreProvider)
        .write(kUpdateFallbackUrlKey, url.trim());
    _ref.invalidate(updateFallbackUrlProvider);
  }
}

final Provider<UpdateSettingsController> updateSettingsControllerProvider =
    Provider<UpdateSettingsController>(UpdateSettingsController.new);

/// 备源 URL 校验：空 = 合法（恢复出厂缺省）；非空须为绝对 http(s) URL。
bool isValidFallbackUrl(String url) {
  final String trimmed = url.trim();
  if (trimmed.isEmpty) return true;
  final Uri? parsed = Uri.tryParse(trimmed);
  return parsed != null &&
      parsed.isAbsolute &&
      (parsed.scheme == 'http' || parsed.scheme == 'https');
}
