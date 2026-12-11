import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/fonts/font_registry.dart';
import '../../core/fonts/font_service.dart';
import '../../core/fonts/font_tokens.dart';
import '../../core/fonts/system_font_catalog.dart';
import '../../core/icons.dart';
import '../../core/nav/overlay_motion.dart';
import '../../core/widgets/app_toast.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';

/// 字体管理页（设计系统 v1.4 §2.2）：十角色字体槽下拉 + Aa 样张预览行 +
/// 导入字体（ttf/otf）/ 读取系统字体 / 删除（引用角色自动回退 system）/ 恢复默认。
class FontManagePage extends ConsumerStatefulWidget {
  const FontManagePage({super.key});

  @override
  ConsumerState<FontManagePage> createState() => _FontManagePageState();
}

class _FontManagePageState extends ConsumerState<FontManagePage> {
  bool _busy = false;

  /// 样张文本（每角色预览行以此排版，Aa 打头便于辨认家族特征）。
  static const String _sample = 'Aa 扫书汇 ·《十日终焉》2026';

  static const Map<FontRole, ({String label, String usage})> _roleInfo =
      <FontRole, ({String label, String usage})>{
        FontRole.display: (label: '展示大字', usage: '书单详情页大标题'),
        FontRole.title: (label: '页面标题', usage: '帖子标题等大号文字'),
        FontRole.headline: (label: '栏目标题', usage: '顶部标题栏、日期分组头'),
        FontRole.cardTitle: (label: '卡片标题', usage: '列表里的书名和帖子标题'),
        FontRole.body: (label: '常规正文', usage: '主文字、按钮与列表项'),
        FontRole.bodyRich: (label: '帖子正文', usage: '楼层内容与书评正文'),
        FontRole.secondary: (label: '摘要文字', usage: '卡片简介与次要说明'),
        FontRole.caption: (label: '辅助信息', usage: '日期、作者、楼层数等小字'),
        FontRole.label: (label: '标签徽标', usage: '推荐/排雷标签、导航文字'),
        FontRole.mono: (label: '等宽字体', usage: '采集日志和时间戳'),
      };

  static TextStyle _styleOf(AppTypography t, FontRole role) => switch (role) {
    FontRole.display => t.display,
    FontRole.title => t.title,
    FontRole.headline => t.headline,
    FontRole.cardTitle => t.cardTitle,
    FontRole.body => t.body,
    FontRole.bodyRich => t.bodyRich,
    FontRole.secondary => t.secondary,
    FontRole.caption => t.caption,
    FontRole.label => t.label,
    FontRole.mono => t.mono,
  };

  Future<void> _import(FontService service) async {
    setState(() => _busy = true);
    final String? error = await service.importPickedFont();
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      _snack(error);
    } else if (service.registry.isNotEmpty) {
      _snack('已导入「${service.registry.last.familyName}」，可以在上方为各位置选用');
    }
  }

  /// 读取系统已安装字体 → 选择 → 加入「我的字体」（复用 importSystemFont 链路）。
  Future<void> _pickSystemFont(FontService service) async {
    setState(() => _busy = true);
    final ({List<SystemFontEntry> fonts, String? error}) scan = await service
        .scanSystemFonts();
    if (!mounted) return;
    setState(() => _busy = false);
    if (scan.error != null) {
      _snack(scan.error!);
      return;
    }
    if (scan.fonts.isEmpty) {
      _snack('未找到可加入的系统字体（支持 ttf / otf / ttc）');
      return;
    }
    final SystemFontEntry? picked = await showDialog<SystemFontEntry>(
      context: context,
      animationStyle: dialogAnimationStyle(context),
      builder: (BuildContext context) =>
          _SystemFontPickerDialog(fonts: scan.fonts),
    );
    if (picked == null || !mounted) return;
    final String? error = await service.importSystemFont(picked);
    if (!mounted) return;
    if (error != null) {
      _snack(error);
      return;
    }
    _snack('已加入「${service.registry.last.familyName}」，可以在上方为各位置选用');
  }

  Future<void> _confirmDelete(FontService service, ImportedFont font) async {
    final AppColors colors = AppColors.of(context);
    final bool? ok = await showDialog<bool>(
      context: context,
      animationStyle: dialogAnimationStyle(context),
      builder: (BuildContext context) => AlertDialog(
        title: const Text('删除字体'),
        content: Text('确定删除「${font.familyName}」？用到它的位置会自动恢复系统默认字体。'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: colors.danger),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final String? error = await service.deleteFont(font.fontId);
    if (error != null) _snack(error);
  }

  Future<void> _resetRoles(FontService service) async {
    final String? error = await service.resetRoles();
    _snack(error ?? '已恢复系统默认字体');
  }

  void _snack(String message) {
    showAppToast(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final FontService service = ref.watch(fontServiceProvider);
    final AppTypography t = AppTypography.of(context);
    final AppColors colors = AppColors.of(context);
    final AppSpacing space = AppSpacing.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('字体管理'),
        actions: <Widget>[
          TextButton(
            onPressed: _busy ? null : () => _resetRoles(service),
            child: const Text('恢复默认'),
          ),
          SizedBox(width: space.space2),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          space.pagePadding,
          space.space4,
          space.pagePadding,
          space.space8,
        ),
        children: <Widget>[
          Text(
            '默认直接使用系统字体。你可以导入喜欢的字体，分别应用到标题、正文等不同位置；'
            '删掉某个字体后，用到的地方会自动恢复系统默认。',
            style: t.secondary.copyWith(color: colors.textMuted),
          ),
          SizedBox(height: space.space6),
          _previewCard(t, colors, space),
          _sectionHeader('各位置字体', t, colors, space),
          Card(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: space.cardPadding,
                vertical: space.space2,
              ),
              child: Column(
                children: <Widget>[
                  for (final FontRole role in FontRole.values) ...<Widget>[
                    if (role != FontRole.values.first)
                      Divider(
                        height: AppMetrics.hairline,
                        color: colors.border,
                      ),
                    _roleRow(role, service, t, colors, space),
                  ],
                ],
              ),
            ),
          ),
          _sectionHeader('我的字体', t, colors, space),
          Card(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: space.cardPadding,
                vertical: space.space2,
              ),
              child: service.registry.isEmpty
                  ? Padding(
                      padding: EdgeInsets.symmetric(vertical: space.space3),
                      child: Text(
                        '暂无导入字体（ttf / otf）',
                        style: t.caption.copyWith(color: colors.textMuted),
                      ),
                    )
                  : Column(
                      children: <Widget>[
                        for (final ImportedFont font
                            in service.registry) ...<Widget>[
                          if (font != service.registry.first)
                            Divider(
                              height: AppMetrics.hairline,
                              color: colors.border,
                            ),
                          _fontRow(font, service, t, colors, space),
                        ],
                      ],
                    ),
            ),
          ),
          SizedBox(height: space.space6),
          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton.icon(
                  onPressed: _busy ? null : () => _import(service),
                  // 设计稿 i-plus（index.html:1047）；color 缺省 → 继承按钮前景（含 _busy 禁用态）。
                  icon: const AppIcon('plus', size: AppMetrics.iconBase),
                  label: Text(_busy ? '导入中…' : '导入字体'),
                  style: FilledButton.styleFrom(
                    minimumSize: Size.fromHeight(AppMetrics.buttonHeight),
                  ),
                ),
              ),
              SizedBox(width: space.space3),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : () => _pickSystemFont(service),
                  icon: const AppIcon('search', size: AppMetrics.iconBase),
                  label: const Text('读取系统字体'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: Size.fromHeight(AppMetrics.buttonHeight),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Aa 样张卡：display 大字 + 富文本正文 + 等宽行，随槽位实时换家族。
  Widget _previewCard(AppTypography t, AppColors colors, AppSpacing space) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(space.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              _sample,
              style: t.display.copyWith(color: colors.text),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: space.space2),
            Text(
              '齐夏坐在桌前，翻开那本泛黄的书册——这段话用来预览帖子正文与推荐语的实际排版效果。',
              style: t.bodyRich.copyWith(color: colors.text),
            ),
            SizedBox(height: space.space2),
            Text(
              'tid 11097754039 · 推荐 9 · 排雷 2 · 41,305 条',
              style: AppTypography.tabular(
                t.mono,
              ).copyWith(color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(
    String text,
    AppTypography t,
    AppColors colors,
    AppSpacing space,
  ) {
    return Padding(
      padding: EdgeInsets.only(top: space.space6, bottom: space.space3),
      child: Text(text, style: t.label.copyWith(color: colors.textMuted)),
    );
  }

  /// 角色行：名称/用途 + Aa 样张（按该角色解析后的 style 排版）+ 槽位下拉。
  Widget _roleRow(
    FontRole role,
    FontService service,
    AppTypography t,
    AppColors colors,
    AppSpacing space,
  ) {
    final ({String label, String usage}) info = _roleInfo[role]!;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: space.space3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  info.label,
                  style: t.label.copyWith(color: colors.textSecondary),
                ),
                Text(
                  info.usage,
                  style: t.caption.copyWith(color: colors.textMuted),
                ),
                SizedBox(height: space.space1),
                Text(
                  _sample,
                  style: _styleOf(t, role).copyWith(color: colors.text),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          SizedBox(width: space.space3),
          _SlotDropdown(role: role, service: service),
        ],
      ),
    );
  }

  Widget _fontRow(
    ImportedFont font,
    FontService service,
    AppTypography t,
    AppColors colors,
    AppSpacing space,
  ) {
    final DateTime d = font.importedAt;
    final String date =
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    return Padding(
      padding: EdgeInsets.symmetric(vertical: space.space2),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  font.familyName,
                  style: t.bodyStrong.copyWith(color: colors.text),
                ),
                Text(
                  '${font.fileName} · 导入于 $date',
                  style: t.caption.copyWith(color: colors.textMuted),
                ),
              ],
            ),
          ),
          IconButton(
            // 无 trash 资产；破坏性动作 = close 染 danger（与左滑删除同款约定）。
            icon: AppIcon(
              'close',
              size: AppMetrics.iconLg,
              color: colors.danger,
            ),
            tooltip: '删除',
            onPressed: _busy ? null : () => _confirmDelete(service, font),
          ),
        ],
      ),
    );
  }
}

/// 单角色槽位下拉：system 或任一已导入字体。
class _SlotDropdown extends StatelessWidget {
  const _SlotDropdown({required this.role, required this.service});

  final FontRole role;
  final FontService service;

  @override
  Widget build(BuildContext context) {
    final AppTypography t = AppTypography.of(context);
    final AppColors colors = AppColors.of(context);
    final FontSlot slot = service.slotOf(role);
    // 防御：槽指向已被删除的字体时按 system 展示（服务层删除时已自动回退）。
    final bool known =
        slot.isSystem ||
        service.registry.any((ImportedFont f) => f.fontId == slot.fontId);
    final FontSlot value = known ? slot : const FontSlot.system();

    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: AppMetrics.fontSlotDropdownMaxWidth,
      ),
      child: Container(
        constraints: const BoxConstraints(minHeight: AppMetrics.inputHeight),
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.of(context).inputPaddingH,
        ),
        clipBehavior: Clip.antiAlias,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.surfaceRaised,
          borderRadius: AppRadius.xlBorder,
          border: Border.all(
            color: colors.borderStrong,
            width: AppMetrics.hairline,
          ),
        ),
        child: DropdownButton<FontSlot>(
          value: value,
          isDense: true,
          isExpanded: true,
          underline: const SizedBox.shrink(),
          borderRadius: AppRadius.mdBorder,
          dropdownColor: colors.surfaceRaised,
          icon: AppIcon(
            'chev',
            size: AppMetrics.iconSm,
            color: colors.textMuted,
          ),
          style: t.bodyStrong.copyWith(color: colors.text),
          items: <DropdownMenuItem<FontSlot>>[
            DropdownMenuItem<FontSlot>(
              value: const FontSlot.system(),
              child: const Text('系统默认'),
            ),
            for (final ImportedFont font in service.registry)
              DropdownMenuItem<FontSlot>(
                value: FontSlot.imported(font.fontId),
                child: Text(
                  font.familyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (FontSlot? next) async {
            if (next == null || next == value) return;
            final String? error = await service.setRoleSlot(role, next);
            if (error != null && context.mounted) {
              showAppToast(context, error);
            }
          },
        ),
      ),
    );
  }
}

/// 系统字体选择弹层：搜索过滤 + 单选列表 + 确认加入「我的字体」。
class _SystemFontPickerDialog extends StatefulWidget {
  const _SystemFontPickerDialog({required this.fonts});

  final List<SystemFontEntry> fonts;

  @override
  State<_SystemFontPickerDialog> createState() =>
      _SystemFontPickerDialogState();
}

class _SystemFontPickerDialogState extends State<_SystemFontPickerDialog> {
  final TextEditingController _query = TextEditingController();
  SystemFontEntry? _selected;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  List<SystemFontEntry> _filtered() {
    final String keyword = _query.text.trim().toLowerCase();
    if (keyword.isEmpty) return widget.fonts;
    return widget.fonts
        .where(
          (SystemFontEntry f) =>
              f.displayName.toLowerCase().contains(keyword) ||
              f.fileName.toLowerCase().contains(keyword),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final AppTypography t = AppTypography.of(context);
    final AppColors colors = AppColors.of(context);
    final AppSpacing space = AppSpacing.of(context);
    final List<SystemFontEntry> fonts = _filtered();

    return AlertDialog(
      title: const Text('读取系统字体'),
      content: SizedBox(
        width: AppMetrics.fontPickerDialogWidth,
        height: AppMetrics.fontPickerDialogHeight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextField(
              controller: _query,
              decoration: const InputDecoration(
                hintText: '搜索字体名',
                isDense: true,
              ),
              onChanged: (String value) => setState(() {}),
            ),
            SizedBox(height: space.space2),
            Expanded(
              child: fonts.isEmpty
                  ? Center(
                      child: Text(
                        '没有匹配的字体',
                        style: t.caption.copyWith(color: colors.textMuted),
                      ),
                    )
                  : ListView.builder(
                      itemCount: fonts.length,
                      itemBuilder: (BuildContext context, int index) {
                        final SystemFontEntry font = fonts[index];
                        final bool selected = identical(font, _selected);
                        return ListTile(
                          dense: true,
                          selected: selected,
                          title: Text(
                            font.displayName,
                            style: t.body.copyWith(color: colors.text),
                          ),
                          subtitle: Text(
                            font.fileName,
                            style: t.caption.copyWith(color: colors.textMuted),
                          ),
                          trailing: selected
                              ? const AppIcon('check', size: AppMetrics.iconSm)
                              : null,
                          onTap: () => setState(() => _selected = font),
                        );
                      },
                    ),
            ),
            SizedBox(height: space.space1),
            Text(
              '仅列出可加载的 ttf / otf / ttc 字体',
              style: t.caption.copyWith(color: colors.textMuted),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: _selected == null
              ? null
              : () => Navigator.of(context).pop(_selected),
          child: const Text('加入我的字体'),
        ),
      ],
    );
  }
}
