import 'package:feiniu_music/app/state/settings_transcode_state.dart';
import 'package:feiniu_music/tv_lite/tv_lite_settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Calls {
  int clears = 0;
  int logouts = 0;
  int size = 5 * 1024 * 1024;
}

Future<void> _pumpSettings(WidgetTester tester, _Calls calls) async {
  tester.view.physicalSize = const Size(960, 540);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => TvLiteSettingsPage(
                  loadCacheSize: () async => calls.size,
                  clearCache: () async {
                    calls.clears++;
                    calls.size = 0;
                  },
                  logout: () async => calls.logouts++,
                  loadVersion: () async => '1.7.2-preview.77',
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppTranscodeSettings.enabled.value = false;
  });

  testWidgets('shows cache size and version, toggles transcoding by remote', (
    tester,
  ) async {
    final calls = _Calls();
    await _pumpSettings(tester, calls);

    expect(find.text('5.0 MB'), findsOneWidget);
    expect(find.text('版本 1.7.2-preview.77'), findsOneWidget);
    expect(find.text('关'), findsWidgets);

    await _press(tester, LogicalKeyboardKey.arrowDown);
    await _press(tester, LogicalKeyboardKey.select);
    expect(AppTranscodeSettings.enabled.value, isTrue);
    await _press(tester, LogicalKeyboardKey.select);
    expect(AppTranscodeSettings.enabled.value, isFalse);

    // 一直往下按，最后一项也会被滚进屏幕。
    for (var i = 0; i < 4; i++) {
      await _press(tester, LogicalKeyboardKey.arrowDown);
    }
    expect(tester.getRect(find.text('扫码看日志')).bottom, lessThanOrEqualTo(540));
  });

  testWidgets('clearing the cache asks first and defaults to cancel', (
    tester,
  ) async {
    final calls = _Calls();
    await _pumpSettings(tester, calls);

    await _press(tester, LogicalKeyboardKey.arrowDown);
    await _press(tester, LogicalKeyboardKey.arrowDown);
    await _press(tester, LogicalKeyboardKey.select);
    expect(find.text('清空音乐缓存'), findsNWidgets(2));
    await _press(tester, LogicalKeyboardKey.select);
    expect(calls.clears, 0);

    await _press(tester, LogicalKeyboardKey.select);
    await _press(tester, LogicalKeyboardKey.arrowRight);
    await _press(tester, LogicalKeyboardKey.select);
    expect(calls.clears, 1);
    expect(find.text('0 KB'), findsOneWidget);
  });

  testWidgets('logout asks first, then returns to the first page', (
    tester,
  ) async {
    final calls = _Calls();
    await _pumpSettings(tester, calls);

    await _press(tester, LogicalKeyboardKey.select);
    await _press(tester, LogicalKeyboardKey.arrowRight);
    await _press(tester, LogicalKeyboardKey.select);

    expect(calls.logouts, 1);
    expect(find.byType(TvLiteSettingsPage), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });

  test('formats cache sizes for the settings row', () {
    expect(formatTvLiteBytes(0), '0 KB');
    expect(formatTvLiteBytes(1536), '2 KB');
    expect(formatTvLiteBytes(5 * 1024 * 1024), '5.0 MB');
    expect(formatTvLiteBytes(300 * 1024 * 1024), '300 MB');
    expect(formatTvLiteBytes(3 * 1024 * 1024 * 1024), '3.0 GB');
  });
}
