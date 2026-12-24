package com.konsou.app

import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    // Back on the first page puts the app in the background, as other apps do,
    // instead of ending it with an edit still to be saved
    override fun popSystemNavigator(): Boolean {
        moveTaskToBack(true)
        return true
    }
}
