import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class AppIconVariant {
  const AppIconVariant({
    required this.id,
    required this.label,
    required this.asset,
  });

  final String id;
  final String label;
  final String asset;
}

/// 桌面图标切换（Android）。
///
/// 当前图标以系统中 activity-alias 的启用状态为准，不单独持久化。
/// [variants] 的 id 必须与 AndroidManifest / AppIconPlugin 中的 alias 一一对应。
class AppIconService {
  static const _channel = MethodChannel('com.feiniu.music/app_icon');

  static const defaultId = 'default';

  static const variants = <AppIconVariant>[
    AppIconVariant(
      id: defaultId,
      label: '默认',
      asset: 'assets/icon/app_icon.png',
    ),
    AppIconVariant(
      id: 'wave',
      label: '声波',
      asset: 'assets/icon/variants/wave.png',
    ),
    AppIconVariant(
      id: 'vinyl',
      label: '黑胶',
      asset: 'assets/icon/variants/vinyl.png',
    ),
    AppIconVariant(
      id: 'headphones',
      label: '耳机',
      asset: 'assets/icon/variants/headphones.png',
    ),
    AppIconVariant(
      id: 'nas',
      label: 'NAS 音乐库',
      asset: 'assets/icon/variants/nas.png',
    ),
    AppIconVariant(
      id: 'wing',
      label: '带翼音符',
      asset: 'assets/icon/variants/wing.png',
    ),
    AppIconVariant(
      id: 'mascot',
      label: '二次元',
      asset: 'assets/icon/variants/mascot.png',
    ),
  ];

  static bool get supported => !kIsWeb && Platform.isAndroid;

  static Future<String> currentIcon() async {
    try {
      return await _channel.invokeMethod<String>('getIcon') ?? defaultId;
    } catch (error) {
      if (kDebugMode) debugPrint('Unable to read app icon: $error');
      return defaultId;
    }
  }

  static Future<bool> setIcon(String id) async {
    try {
      await _channel.invokeMethod<void>('setIcon', {'id': id});
      return true;
    } catch (error) {
      if (kDebugMode) debugPrint('Unable to switch app icon to $id: $error');
      return false;
    }
  }
}
