import 'dart:async';

import 'package:flutter/material.dart';

import '../app/services/app_update_service.dart';
import '../app/services/audio/stream_cache_service.dart';
import '../app/services/feiniu/auth_service.dart';
import '../app/state/settings_transcode_state.dart';
import '../components/dialog/debug_log_qr_dialog.dart';
import 'tv_lite_diagnostics.dart';
import 'tv_lite_focusable.dart';

Future<int> _streamCacheSize() => StreamCacheService.instance.totalSize();

Future<void> _clearStreamCache() => StreamCacheService.instance.clearAll();

Future<void> _logout() => AuthService.instance.logout();

Future<String> _currentVersion() => AppUpdateService.instance.currentVersion();

/// 精简版设置：只放电视上用得到的几项，上下键逐行移动。
class TvLiteSettingsPage extends StatefulWidget {
  final Future<int> Function() loadCacheSize;
  final Future<void> Function() clearCache;
  final Future<void> Function() logout;
  final Future<String> Function() loadVersion;

  const TvLiteSettingsPage({
    super.key,
    this.loadCacheSize = _streamCacheSize,
    this.clearCache = _clearStreamCache,
    this.logout = _logout,
    this.loadVersion = _currentVersion,
  });

  @override
  State<TvLiteSettingsPage> createState() => _TvLiteSettingsPageState();
}

class _TvLiteSettingsPageState extends State<TvLiteSettingsPage> {
  int? _cacheBytes;
  bool _clearing = false;
  String _version = '';

  @override
  void initState() {
    super.initState();
    unawaited(AppTranscodeSettings.ensureLoaded());
    unawaited(_loadCacheSize());
    unawaited(_loadVersion());
  }

  Future<void> _loadCacheSize() async {
    final bytes = await widget.loadCacheSize();
    if (mounted) setState(() => _cacheBytes = bytes);
  }

  Future<void> _loadVersion() async {
    final version = await widget.loadVersion();
    if (mounted) setState(() => _version = version);
  }

  Future<void> _clearCache() async {
    if (_clearing) return;
    final confirmed = await _confirm(
      title: '清空音乐缓存',
      content: '已缓存的歌曲会被删除，下次播放需要重新下载。',
      action: '清空',
    );
    if (!confirmed || !mounted) return;
    setState(() => _clearing = true);
    TvLiteDiagnostics.instance.logEvent('清空音乐缓存');
    await widget.clearCache();
    if (!mounted) return;
    setState(() => _clearing = false);
    await _loadCacheSize();
  }

  Future<void> _logoutAndLeave() async {
    final confirmed = await _confirm(
      title: '退出登录',
      content: '退出后需要重新登录才能播放。',
      action: '退出登录',
    );
    if (!confirmed || !mounted) return;
    TvLiteDiagnostics.instance.logEvent('退出登录');
    final navigator = Navigator.of(context);
    await widget.logout();
    navigator.popUntil((route) => route.isFirst);
  }

  /// 默认焦点放在「取消」上，避免误按确认键直接执行。
  Future<bool> _confirm({
    required String title,
    required String content,
    required String action,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      routeSettings: RouteSettings(name: title),
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            autofocus: true,
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final diagnostics = TvLiteDiagnostics.instance;
    final auth = AuthService.instance;
    final last = diagnostics.lastPeriod.value;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(48, 28, 48, 28),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text('设置', style: theme.textTheme.headlineSmall),
                const Spacer(),
                Text(
                  _version.isEmpty ? '' : '版本 $_version',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const _SectionTitle('账号'),
            _InfoRow(
              label: '当前账号',
              value:
                  '${auth.username.value ?? ''}  ${auth.serverUrl.value ?? ''}'
                      .trim(),
            ),
            _ActionRow(
              label: '退出登录',
              autofocus: true,
              onSelect: _logoutAndLeave,
            ),
            const _SectionTitle('播放'),
            ValueListenableBuilder<bool>(
              valueListenable: AppTranscodeSettings.enabled,
              builder: (context, enabled, _) => _ActionRow(
                label: '服务器转码',
                value: enabled ? '开' : '关',
                onSelect: () => AppTranscodeSettings.setEnabled(!enabled),
              ),
            ),
            const _SectionTitle('存储'),
            _ActionRow(
              label: '清空音乐缓存',
              value: _clearing
                  ? '正在清空…'
                  : _cacheBytes == null
                  ? '计算中…'
                  : formatTvLiteBytes(_cacheBytes!),
              onSelect: _clearCache,
            ),
            const _SectionTitle('诊断'),
            _InfoRow(label: '本分钟', value: diagnostics.snapshot().describe()),
            if (last != null) _InfoRow(label: '上一分钟', value: last.describe()),
            ValueListenableBuilder<bool>(
              valueListenable: diagnostics.showPerformanceOverlay,
              builder: (context, show, _) => _ActionRow(
                label: '帧耗时图',
                value: show ? '开' : '关',
                onSelect: () =>
                    diagnostics.showPerformanceOverlay.value = !show,
              ),
            ),
            _ActionRow(
              label: '扫码看日志',
              onSelect: () => DebugLogQrDialog.show(context),
            ),
          ],
        ),
      ),
    );
  }
}

String formatTvLiteBytes(int bytes) {
  if (bytes < 1024 * 1024) return '${(bytes / 1024).ceil()} KB';
  final mb = bytes / (1024 * 1024);
  if (mb < 1024) return '${mb.toStringAsFixed(mb < 10 ? 1 : 0)} MB';
  return '${(mb / 1024).toStringAsFixed(1)} GB';
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 6),
      child: Text(
        text,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      child: _RowContent(label: label, value: value),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final String label;
  final String? value;
  final bool autofocus;
  final VoidCallback onSelect;

  const _ActionRow({
    required this.label,
    required this.onSelect,
    this.value,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    return TvLiteFocusable(
      autofocus: autofocus,
      onSelect: onSelect,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: _RowContent(label: label, value: value),
    );
  }
}

class _RowContent extends StatelessWidget {
  final String label;
  final String? value;

  const _RowContent({required this.label, this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(label, style: theme.textTheme.titleMedium),
        const SizedBox(width: 24),
        Expanded(
          child: Text(
            value ?? '',
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
