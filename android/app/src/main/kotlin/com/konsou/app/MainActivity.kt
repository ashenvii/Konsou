package com.konsou.app

import android.content.ActivityNotFoundException
import android.content.Intent
import android.graphics.drawable.ColorDrawable
import android.os.Build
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
        // the other end is lib/app/system_colors.dart
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "konsou/colors")
            .setMethodCallHandler { call, result ->
                if (call.method != "setColors") {
                    result.notImplemented()
                } else {
                    setColors(
                        light = call.argument<Boolean>("light") == true,
                        asDevice = call.argument<Boolean>("asDevice") == true,
                        // over 31 bits, so Dart sends it as a long
                        ground = call.argument<Number>("ground")!!.toInt(),
                    )
                    result.success(null)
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

    // What stands behind Flutter, and on Android 12 and up what stands while
    // Konsou starts the next time
    private fun setColors(light: Boolean, asDevice: Boolean, ground: Int) {
        window.setBackgroundDrawable(ColorDrawable(ground))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            splashScreen.setSplashScreenTheme(
                when {
                    asDevice -> R.style.DeviceLaunchTheme
                    light -> R.style.WhiteLaunchTheme
                    else -> R.style.LaunchTheme
                },
            )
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
