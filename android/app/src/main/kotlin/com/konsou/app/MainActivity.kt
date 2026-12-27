package com.konsou.app

import android.content.ActivityNotFoundException
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    // Back on the first page puts the app in the background, as other apps do,
    // instead of ending it with an edit still to be saved
    override fun popSystemNavigator(): Boolean {
        moveTaskToBack(true)
        return true
    }

    override fun onResume() {
        super.onResume()
        stopService(Intent(this, SignInService::class.java))
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // the other end is lib/app/share_text.dart
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "konsou/share")
            .setMethodCallHandler { call, result ->
                val text = call.arguments as? String
                when {
                    call.method != "shareText" -> result.notImplemented()
                    text == null -> result.error("no_text", null, null)
                    else -> shareText(text, result)
                }
            }
        // the other end is lib/app/open_browser.dart
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "konsou/sign_in")
            .setMethodCallHandler { call, result ->
                if (call.method != "stayAwake") {
                    result.notImplemented()
                } else {
                    // Konsou is in front here, so it may start one
                    startService(Intent(this, SignInService::class.java))
                    result.success(null)
                }
            }
    }

    private fun shareText(text: String, result: MethodChannel.Result) {
        val send = Intent(Intent.ACTION_SEND)
            .setType("text/plain")
            .putExtra(Intent.EXTRA_TEXT, text)
        try {
            startActivity(Intent.createChooser(send, null))
            result.success(null)
        } catch (error: ActivityNotFoundException) {
            result.error("no_app", error.message, null)
        }
    }
}
