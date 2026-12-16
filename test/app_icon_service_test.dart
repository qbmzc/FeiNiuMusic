import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:feiniu_music/app/services/app_icon_service.dart';
import 'package:feiniu_music/pages/settings/app_icon_settings_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.feiniu.music/app_icon');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('每个图标都有对应的启动器 alias、Android 图标和预览图', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    final plugin = File(
      'android/app/src/main/kotlin/com/feiniu/music/AppIconPlugin.kt',
    ).readAsStringSync();

    for (final variant in AppIconService.variants) {
      final alias =
          'Launcher${variant.id[0].toUpperCase()}'
          '${variant.id.substring(1)}';
      expect(manifest, contains('android:name=".$alias"'));
      expect(plugin, contains('"${variant.id}" to "$alias"'));
      expect(File(variant.asset).existsSync(), isTrue, reason: variant.asset);
      if (variant.id != AppIconService.defaultId) {
        expect(
          File(
            'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_${variant.id}.png',
          ).existsSync(),
          isTrue,
        );
      }
    }
  });

  test('原生通道不可用时当前图标回退为默认、切换返回失败', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      throw PlatformException(code: 'unavailable');
    });

    expect(await AppIconService.currentIcon(), AppIconService.defaultId);
    expect(await AppIconService.setIcon('wave'), isFalse);
  });

  testWidgets('点击图标后调用原生切换并选中该图标', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return call.method == 'getIcon' ? 'default' : null;
    });

    await tester.pumpWidget(const MaterialApp(home: AppIconSettingsPage()));
    await tester.pump();

    await tester.tap(find.text('黑胶'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));

    expect(calls.last.method, 'setIcon');
    expect(calls.last.arguments, {'id': 'vinyl'});
    final selected = tester.widget<Semantics>(
      find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.label == '黑胶',
      ),
    );
    expect(selected.properties.selected, isTrue);
  });
}
