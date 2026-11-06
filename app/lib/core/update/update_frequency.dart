enum UpdateCheckFrequency {
  disabled('关闭'),
  startup('每次启动'),
  daily('每天', Duration(days: 1)),
  weekly('每周', Duration(days: 7)),
  monthly('每月', Duration(days: 30));

  const UpdateCheckFrequency(this.label, [this.interval]);

  final String label;
  final Duration? interval;

  static UpdateCheckFrequency parse(String? value) => values.firstWhere(
    (UpdateCheckFrequency frequency) => frequency.name == value,
    orElse: () => daily,
  );

  bool isDue(DateTime now, DateTime? lastCheck, {required bool atStartup}) {
    if (this == disabled) return false;
    if (this == startup) return atStartup;
    if (lastCheck == null || lastCheck.isAfter(now)) return true;
    return now.difference(lastCheck) >= interval!;
  }
}
