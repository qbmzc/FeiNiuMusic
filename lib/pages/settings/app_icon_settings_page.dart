import 'package:flutter/material.dart';

import '../../app/services/app_icon_service.dart';
import '../../components/index.dart';

class AppIconSettingsPage extends StatefulWidget {
  const AppIconSettingsPage({super.key});

  @override
  State<AppIconSettingsPage> createState() => _AppIconSettingsPageState();
}

class _AppIconSettingsPageState extends State<AppIconSettingsPage> {
  String? _currentId;
  bool _switching = false;

  @override
  void initState() {
    super.initState();
    _loadCurrent();
  }

  Future<void> _loadCurrent() async {
    final id = await AppIconService.currentIcon();
    if (!mounted) return;
    setState(() => _currentId = id);
  }

  Future<void> _select(AppIconVariant variant) async {
    if (_switching || variant.id == _currentId) return;
    setState(() => _switching = true);
    final ok = await AppIconService.setIcon(variant.id);
    if (!mounted) return;
    setState(() {
      _switching = false;
      if (ok) _currentId = variant.id;
    });
    AppToast.show(
      context,
      ok ? '已切换为「${variant.label}」，桌面可能需要几秒刷新' : '切换失败，请稍后重试',
      type: ok ? ToastType.success : ToastType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = AppPageScaffold.scrollableBottomPadding(
      context,
      showMiniPlayer: false,
    );
    return AppPageScaffold(
      extendBodyBehindAppBar: true,
      appBar: const AppTopBar(
        title: '应用图标',
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      showMiniPlayer: false,
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, bottomPadding),
        children: [
          AppSettingSection(
            title: '桌面图标',
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 16,
                children: [
                  for (final variant in AppIconService.variants)
                    _AppIconOption(
                      variant: variant,
                      selected: variant.id == _currentId,
                      onTap: () => _select(variant),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '切换后部分桌面会短暂刷新，已添加到桌面的快捷方式可能需要重新添加。',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AppIconOption extends StatelessWidget {
  const _AppIconOption({
    required this.variant,
    required this.selected,
    required this.onTap,
  });

  final AppIconVariant variant;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: variant.label,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: SizedBox(
          width: 84,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    width: 2,
                    color: selected ? colorScheme.primary : Colors.transparent,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.asset(variant.asset, width: 64, height: 64),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                variant.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: selected ? colorScheme.primary : null,
                  fontWeight: selected ? FontWeight.w600 : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
