package com.example.owe_me

import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Tells Dart the Android API level: from Android 13 (API 33) the
        // system previews copied text, so the app skips its own "Valor
        // copiado" snackbar (SystemClipboardPreview on the Dart side).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "owe_me/platform")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "androidSdkInt" -> result.success(Build.VERSION.SDK_INT)
                    else -> result.notImplemented()
                }
            }
    }
}
