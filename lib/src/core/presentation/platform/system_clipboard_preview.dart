import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Whether the system shows its own preview of what the app copies.
///
/// Android 13 (API 33) and later show a preview of copied text in a corner of
/// the screen, and Android's guidance is that the app should not repeat it
/// with a toast or snackbar of its own (`docs/design/proposta.md` §3.7 A).
/// iOS and older Android versions show nothing, so the app confirms the copy
/// itself.
///
/// The Android version comes from `MainActivity` over a method channel, so no
/// plugin is needed just to read it.
abstract final class SystemClipboardPreview {
  @visibleForTesting
  static const MethodChannel channel = MethodChannel('owe_me/platform');

  /// The first Android API level that previews copied text.
  static const int _firstAndroidSdkWithPreview = 33;

  /// True on Android 13 or later. False elsewhere, and when the version
  /// can't be read: then the app confirms the copy itself, which at worst
  /// shows the confirmation twice.
  static Future<bool> isShown() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    try {
      final sdk = await channel.invokeMethod<int>('androidSdkInt');
      return sdk != null && sdk >= _firstAndroidSdkWithPreview;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
