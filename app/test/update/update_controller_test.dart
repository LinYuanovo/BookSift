/// 更新控制器测试（plain test()；ProviderContainer + 脚本化 dio，零 widget 零网络）。
///
/// 覆盖：启动静默检查调度（幂等 / 零延迟注入 / 不阻塞）、双源失败静默落 failed、
/// updateAvailableProvider 暴露口径、manualCheck 返回结果。
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:booksift/core/update/update_controller.dart';
import 'package:booksift/core/update/update_service.dart';
import 'package:booksift/core/update/update_frequency.dart';

import 'support.dart';

/// 轮询等待控制器落入指定状态（plain test 真实时钟；脚本化请求都是立即完成的微任务，
/// 正常几毫秒内收敛；落入其它终态立刻 fail 并带失败归类，便于定位脚本错误）。
Future<UpdateCheckState> waitStatus(
  ProviderContainer container,
  UpdateStatus expected, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  final DateTime deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    final UpdateCheckState state = container.read(updateControllerProvider);
    if (state.status == expected) return state;
    if (state.status != UpdateStatus.idle &&
        state.status != UpdateStatus.checking) {
      fail(
        '状态落入 ${state.status}（期望 $expected）：'
        'primary=${state.result?.primaryFailure} fallback=${state.result?.fallbackFailure}',
      );
    }
    await Future<void>.delayed(const Duration(milliseconds: 2));
  }
  fail(
    '等待状态 $expected 超时；当前 ${container.read(updateControllerProvider).status}',
  );
}

void main() {
  test('前台检查与启动检查重叠时，每次启动仍检查一次', () async {
    final InMemoryUpdateSettingsStore store = InMemoryUpdateSettingsStore()
      ..values[kUpdateCheckFrequencyKey] = 'startup';
    final ScriptedAdapter adapter = ScriptedAdapter(<String, ScriptedResponse>{
      kControllerGithubUrl: ScriptedResponse(
        githubReleaseJson(withSha256Asset: false),
      ),
    });
    final ProviderContainer container = ProviderContainer(
      overrides: updateTestOverrides(adapter: adapter, store: store),
    );
    addTearDown(container.dispose);
    final UpdateController controller = container.read(
      updateControllerProvider.notifier,
    );

    final Future<void> foreground = controller.checkAutomatically();
    final Future<void> startup = controller.checkAutomatically(atStartup: true);
    final Future<void> repeatedStartup = controller.checkAutomatically(
      atStartup: true,
    );
    await Future.wait(<Future<void>>[foreground, startup, repeatedStartup]);

    expect(adapter.requests.length, 1);
    expect(container.read(updateControllerProvider).automatic, isTrue);
    expect(
      container.read(updateControllerProvider).status,
      UpdateStatus.updateAvailable,
    );
    await controller.checkAutomatically(atStartup: true);
    expect(adapter.requests.length, 1);
  });

  test('检查期间关闭自动更新，返回结果不再触发自动弹窗', () async {
    final ScriptedAdapter adapter = ScriptedAdapter(<String, ScriptedResponse>{
      kControllerGithubUrl: ScriptedResponse(
        githubReleaseJson(withSha256Asset: false),
        delay: const Duration(milliseconds: 30),
      ),
    });
    final ProviderContainer container = ProviderContainer(
      overrides: updateTestOverrides(adapter: adapter),
    );
    addTearDown(container.dispose);
    final Future<void> checking = container
        .read(updateControllerProvider.notifier)
        .checkAutomatically(atStartup: true);
    while (adapter.requests.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    await container
        .read(updateSettingsControllerProvider)
        .setCheckFrequency(UpdateCheckFrequency.disabled);
    await checking;
    expect(
      container.read(updateControllerProvider).status,
      UpdateStatus.updateAvailable,
    );
    expect(container.read(updateControllerProvider).automatic, isFalse);
  });

  test('所有频率到期边界、时钟回退与损坏设置', () {
    final DateTime now = DateTime.utc(2026, 11, 7, 10);
    expect(UpdateCheckFrequency.parse(null), UpdateCheckFrequency.daily);
    expect(UpdateCheckFrequency.parse('invalid'), UpdateCheckFrequency.daily);
    expect(
      UpdateCheckFrequency.disabled.isDue(now, null, atStartup: true),
      isFalse,
    );
    expect(
      UpdateCheckFrequency.startup.isDue(now, now, atStartup: true),
      isTrue,
    );
    expect(
      UpdateCheckFrequency.startup.isDue(now, null, atStartup: false),
      isFalse,
    );
    for (final UpdateCheckFrequency frequency in <UpdateCheckFrequency>[
      UpdateCheckFrequency.daily,
      UpdateCheckFrequency.weekly,
      UpdateCheckFrequency.monthly,
    ]) {
      expect(frequency.isDue(now, null, atStartup: true), isTrue);
      expect(
        frequency.isDue(now, now.add(const Duration(days: 1)), atStartup: true),
        isTrue,
      );
      final DateTime boundary = now.subtract(frequency.interval!);
      expect(frequency.isDue(now, boundary, atStartup: false), isTrue);
      expect(
        frequency.isDue(
          now,
          boundary.add(const Duration(seconds: 1)),
          atStartup: true,
        ),
        isFalse,
      );
    }
  });

  test('关闭自动检查不请求；手动检查仍可用', () async {
    final InMemoryUpdateSettingsStore store = InMemoryUpdateSettingsStore()
      ..values[kUpdateCheckFrequencyKey] = 'disabled';
    final ScriptedAdapter adapter = ScriptedAdapter(<String, ScriptedResponse>{
      kControllerGithubUrl: ScriptedResponse(
        githubReleaseJson(withSha256Asset: false),
      ),
    });
    final ProviderContainer container = ProviderContainer(
      overrides: updateTestOverrides(adapter: adapter, store: store),
    );
    addTearDown(container.dispose);
    final UpdateController controller = container.read(
      updateControllerProvider.notifier,
    );
    await controller.checkAutomatically(atStartup: true);
    expect(adapter.requests, isEmpty);
    await controller.manualCheck();
    expect(adapter.requests.length, 1);
    expect(container.read(updateControllerProvider).automatic, isFalse);
  });

  test('成功时间跨容器持久化，到期才检查；每次启动每个会话只查一次', () async {
    final InMemoryUpdateSettingsStore store = InMemoryUpdateSettingsStore();
    final ScriptedAdapter adapter = ScriptedAdapter(<String, ScriptedResponse>{
      kControllerGithubUrl: ScriptedResponse(
        githubReleaseJson(withSha256Asset: false),
      ),
    });
    DateTime now = DateTime.utc(2026, 11, 7);
    ProviderContainer mount() {
      final ProviderContainer container = ProviderContainer(
        overrides: <Override>[
          ...updateTestOverrides(adapter: adapter, store: store),
          updateClockProvider.overrideWithValue(() => now),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    await mount()
        .read(updateControllerProvider.notifier)
        .checkAutomatically(atStartup: true);
    expect(store.values[kUpdateLastCheckKey], now.toIso8601String());
    await mount()
        .read(updateControllerProvider.notifier)
        .checkAutomatically(atStartup: true);
    expect(adapter.requests.length, 1);
    now = now.add(const Duration(days: 1));
    await mount().read(updateControllerProvider.notifier).checkAutomatically();
    expect(adapter.requests.length, 2);
    store.values[kUpdateCheckFrequencyKey] = 'startup';
    final UpdateController controller = mount().read(
      updateControllerProvider.notifier,
    );
    await controller.checkAutomatically(atStartup: true);
    await controller.checkAutomatically(atStartup: true);
    await controller.checkAutomatically();
    expect(adapter.requests.length, 3);
    await mount()
        .read(updateControllerProvider.notifier)
        .checkAutomatically(atStartup: true);
    expect(adapter.requests.length, 4);
  });

  test('网络失败不记录成功时间，短时间恢复前台不重复请求，重启可以重试', () async {
    final InMemoryUpdateSettingsStore store = InMemoryUpdateSettingsStore();
    final ScriptedAdapter adapter = ScriptedAdapter(<String, ScriptedResponse>{
      kControllerGithubUrl: ScriptedResponse.networkError(),
    });
    final ProviderContainer container = ProviderContainer(
      overrides: updateTestOverrides(adapter: adapter, store: store),
    );
    addTearDown(container.dispose);
    final UpdateController controller = container.read(
      updateControllerProvider.notifier,
    );
    await controller.checkAutomatically(atStartup: true);
    await controller.checkAutomatically();
    expect(store.values[kUpdateLastCheckKey], isNull);
    expect(adapter.requests.length, 1);
    final ProviderContainer restarted = ProviderContainer(
      overrides: updateTestOverrides(adapter: adapter, store: store),
    );
    addTearDown(restarted.dispose);
    await restarted
        .read(updateControllerProvider.notifier)
        .checkAutomatically(atStartup: true);
    expect(adapter.requests.length, 2);
  });

  test('并发自动与手动检查合并，结果只由手动调用展示', () async {
    final ScriptedAdapter adapter = ScriptedAdapter(<String, ScriptedResponse>{
      kControllerGithubUrl: ScriptedResponse(
        githubReleaseJson(withSha256Asset: false),
        delay: const Duration(milliseconds: 30),
      ),
    });
    final ProviderContainer container = ProviderContainer(
      overrides: updateTestOverrides(adapter: adapter),
    );
    addTearDown(container.dispose);
    final UpdateController controller = container.read(
      updateControllerProvider.notifier,
    );
    final Future<void> automatic = controller.checkAutomatically(
      atStartup: true,
    );
    while (adapter.requests.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    final Future<UpdateCheckResult> manual = controller.manualCheck();
    await automatic;
    expect((await manual).outcome, UpdateOutcome.updateAvailable);
    expect(adapter.requests.length, 1);
    expect(container.read(updateControllerProvider).automatic, isFalse);
  });

  test('初始化 = idle，build() 无副作用（不自行发请求/起检查）', () {
    final ScriptedAdapter adapter = ScriptedAdapter(
      <String, ScriptedResponse>{},
    );
    final ProviderContainer container = ProviderContainer(
      overrides: updateTestOverrides(adapter: adapter),
    );
    addTearDown(container.dispose);
    expect(container.read(updateControllerProvider).status, UpdateStatus.idle);
    expect(container.read(updateAvailableProvider), isNull);
    expect(adapter.requests, isEmpty);
  });

  test('启动静默检查：ensureStartupCheckScheduled 幂等，零延迟后落 updateAvailable', () async {
    final ScriptedAdapter adapter = ScriptedAdapter(<String, ScriptedResponse>{
      kControllerGithubUrl: ScriptedResponse(
        githubReleaseJson(withSha256Asset: false),
      ),
    });
    final ProviderContainer container = ProviderContainer(
      overrides: updateTestOverrides(adapter: adapter),
    );
    addTearDown(container.dispose);

    final UpdateController controller = container.read(
      updateControllerProvider.notifier,
    );
    controller.ensureStartupCheckScheduled();
    controller.ensureStartupCheckScheduled(); // 幂等：第二次 no-op（不会双份请求）

    final UpdateCheckState state = await waitStatus(
      container,
      UpdateStatus.updateAvailable,
    );
    expect(state.info?.version, '1.1.0');
    expect(state.info?.source, UpdateSourceKind.github);
    expect(container.read(updateAvailableProvider)?.version, '1.1.0');
    expect(adapter.requestedUrls, <String>[kControllerGithubUrl]);
  });

  test('双源失败 → failed 静默：updateAvailableProvider null，不抛异常', () async {
    final InMemoryUpdateSettingsStore store = InMemoryUpdateSettingsStore()
      ..values[kUpdateFallbackUrlKey] = kTestFallbackUrl;
    final ScriptedAdapter adapter = ScriptedAdapter(<String, ScriptedResponse>{
      kControllerGithubUrl: ScriptedResponse.networkError(),
      kTestFallbackUrl: const ScriptedResponse(
        '{"message":"gone"}',
        status: 404,
      ),
    });
    final ProviderContainer container = ProviderContainer(
      overrides: updateTestOverrides(adapter: adapter, store: store),
    );
    addTearDown(container.dispose);

    container
        .read(updateControllerProvider.notifier)
        .ensureStartupCheckScheduled();
    final UpdateCheckState state = await waitStatus(
      container,
      UpdateStatus.failed,
    );
    expect(state.result?.primaryFailure?.kind, UpdateFetchFailureKind.network);
    expect(
      state.result?.fallbackFailure?.kind,
      UpdateFetchFailureKind.notFound,
    );
    expect(container.read(updateAvailableProvider), isNull);
    expect(adapter.requestedUrls, <String>[
      kControllerGithubUrl,
      kTestFallbackUrl,
    ]);
  });

  test('主源 403 + 已配置备源 200 → 静默检查自动切源成功', () async {
    final InMemoryUpdateSettingsStore store = InMemoryUpdateSettingsStore()
      ..values[kUpdateFallbackUrlKey] = kTestFallbackUrl;
    final ScriptedAdapter adapter = ScriptedAdapter(<String, ScriptedResponse>{
      kControllerGithubUrl: const ScriptedResponse(
        '{"message":"rate limit"}',
        status: 403,
      ),
      kTestFallbackUrl: ScriptedResponse(versionJson()),
    });
    final ProviderContainer container = ProviderContainer(
      overrides: updateTestOverrides(adapter: adapter, store: store),
    );
    addTearDown(container.dispose);

    container
        .read(updateControllerProvider.notifier)
        .ensureStartupCheckScheduled();
    final UpdateCheckState state = await waitStatus(
      container,
      UpdateStatus.updateAvailable,
    );
    expect(state.info?.source, UpdateSourceKind.staticJson);
    expect(state.info?.versionCode, 120);
  });

  test('备源未配置（出厂缺省）→ 仅主源单请求', () async {
    final ScriptedAdapter adapter = ScriptedAdapter(<String, ScriptedResponse>{
      kControllerGithubUrl: ScriptedResponse.networkError(),
    });
    final ProviderContainer container = ProviderContainer(
      overrides: updateTestOverrides(adapter: adapter),
    );
    addTearDown(container.dispose);

    final UpdateCheckResult result = await container
        .read(updateControllerProvider.notifier)
        .manualCheck();
    expect(result.outcome, UpdateOutcome.failed);
    expect(result.fallbackFailure, isNull);
    expect(adapter.requestedUrls, <String>[kControllerGithubUrl]);
    expect(
      container.read(updateControllerProvider).status,
      UpdateStatus.failed,
    );
  });

  test('manualCheck 返回结果（upToDate 口径：tag == 本地版本）', () async {
    final ScriptedAdapter adapter = ScriptedAdapter(<String, ScriptedResponse>{
      kControllerGithubUrl: ScriptedResponse(
        githubReleaseJson(tag: 'v1.0.0', withSha256Asset: false),
      ),
    });
    final ProviderContainer container = ProviderContainer(
      overrides: updateTestOverrides(adapter: adapter),
    );
    addTearDown(container.dispose);

    final UpdateCheckResult result = await container
        .read(updateControllerProvider.notifier)
        .manualCheck();
    expect(result.outcome, UpdateOutcome.upToDate);
    expect(result.info?.version, '1.0.0');
    expect(container.read(updateAvailableProvider), isNull);
  });
}
