String updateNotesText(String notes) {
  final List<String> lines = notes.replaceAll('\r\n', '\n').split('\n');
  final RegExp heading = RegExp(r'^\s{0,3}(#{1,6})\s+(.+?)\s*#*\s*$');
  final RegExp changesTitle = RegExp(
    r'^(更新内容|更新日志|版本更新|变更内容|变更日志|changelog|release notes|what[’\x27]s (new|changed)|changes)\s*[:：]?$',
    caseSensitive: false,
  );
  int start = 0;
  int end = lines.length;
  int? sectionLevel;
  for (int index = 0; index < lines.length; index++) {
    final RegExpMatch? match = heading.firstMatch(lines[index]);
    if (match == null) continue;
    if (sectionLevel != null && match.group(1)!.length <= sectionLevel) {
      end = index;
      break;
    }
    if (sectionLevel == null &&
        changesTitle.hasMatch(match.group(2)!.replaceAll('*', '').trim())) {
      sectionLevel = match.group(1)!.length;
      start = index + 1;
    }
  }
  return lines
      .sublist(start, end)
      .join('\n')
      .replaceAll(RegExp(r'<!--[^]*?-->'), '')
      .replaceAll(RegExp(r'^\s*(```|~~~).*$', multiLine: true), '')
      .replaceAllMapped(
        RegExp(r'!?\[([^\]]+)\]\([^\n)]*\)'),
        (Match match) => match.group(1)!,
      )
      .replaceAll(RegExp(r'^\s{0,3}#{1,6}\s+', multiLine: true), '')
      .replaceAll(RegExp(r'^\s*>\s?', multiLine: true), '')
      .replaceAll(
        RegExp(r'^\s*[-*+]\s+(?:\[[ xX]\]\s*)?', multiLine: true),
        '• ',
      )
      .replaceAll(RegExp(r'^\s*([-*_])\1{2,}\s*$', multiLine: true), '')
      .replaceAll(RegExp(r'`+|\*\*|__|~~'), '')
      .replaceAllMapped(
        RegExp(r'\*([^*\n]+)\*'),
        (Match match) => match.group(1)!,
      )
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}
