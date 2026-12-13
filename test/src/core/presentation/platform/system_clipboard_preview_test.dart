import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/platform/system_clipboard_preview.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  /// Makes `MainActivity` answer with [sdkInt] as the Android API level.
  void answerSdk(int sdkInt) {
    messenger.setMockMethodCallHandler(SystemClipboardPreview.channel, (
      call,
    ) async {
      if (call.method == 'androidSdkInt') return sdkInt;
      return null;
    });
  }

  tearDown(() {
    messenger.setMockMethodCallHandler(SystemClipboardPreview.channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  group('SystemClipboardPreview.isShown', () {
    test('On Android 13 (API 33), the system shows the preview', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      answerSdk(33);

      expect(await SystemClipboardPreview.isShown(), isTrue);
    });

    test('On Android 15 (API 35), the system shows the preview', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      answerSdk(35);

      expect(await SystemClipboardPreview.isShown(), isTrue);
    });

    test('On Android 12L (API 32), it does not', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      answerSdk(32);

      expect(await SystemClipboardPreview.isShown(), isFalse);
    });

    test('On iOS, it does not, and Android is not asked', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      var asked = false;
      messenger.setMockMethodCallHandler(SystemClipboardPreview.channel, (
        call,
      ) async {
        asked = true;
        return 35;
      });

      expect(await SystemClipboardPreview.isShown(), isFalse);
      expect(asked, isFalse);
    });

    test(
      'When the version cannot be read, it assumes there is no preview',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        // No handler: the call fails as if MainActivity didn't answer.

        expect(await SystemClipboardPreview.isShown(), isFalse);
      },
    );

    test('When the platform reports an error, it assumes there is no '
        'preview', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      messenger.setMockMethodCallHandler(
        SystemClipboardPreview.channel,
        (call) async => throw PlatformException(code: 'boom'),
      );

      expect(await SystemClipboardPreview.isShown(), isFalse);
    });
  });
}
