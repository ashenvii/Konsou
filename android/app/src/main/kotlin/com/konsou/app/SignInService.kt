package com.konsou.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper

// Keeps Konsou awake while Google's page lies over it. Android freezes an app
// ten seconds after another covers it, and a frozen one cannot take the answer
// Google's page brings back, so that page would load forever. MainActivity ends
// this as soon as Konsou is in front again.
class SignInService : Service() {
    private val clock = Handler(Looper.getMainLooper())

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val notice = buildNotice()
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                startForeground(NOTICE, notice, ServiceInfo.FOREGROUND_SERVICE_TYPE_SHORT_SERVICE)
            } else {
                startForeground(NOTICE, notice)
            }
        } catch (error: IllegalStateException) {
            // Android says no, and signing in goes on as well as it can
            stopSelf()
            return START_NOT_STICKY
        }
        clock.removeCallbacksAndMessages(null)
        clock.postDelayed({ stopSelf() }, LONGEST)
        return START_NOT_STICKY
    }

    // Android 14 and up give it about three minutes
    override fun onTimeout(startId: Int) = stopSelf()

    override fun onDestroy() {
        clock.removeCallbacksAndMessages(null)
        super.onDestroy()
    }

    private fun buildNotice(): Notification {
        val builder =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                getSystemService(NotificationManager::class.java).createNotificationChannel(
                    NotificationChannel(CHANNEL, "Google sign-in", NotificationManager.IMPORTANCE_LOW),
                )
                Notification.Builder(this, CHANNEL)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(this)
            }
        return builder
            .setSmallIcon(android.R.drawable.stat_notify_sync)
            .setContentTitle("Signing in to Google")
            .build()
    }

    private companion object {
        const val NOTICE = 1
        const val CHANNEL = "sign_in"

        // as long as Konsou waits for Google's answer
        const val LONGEST = 10 * 60 * 1000L
    }
}
