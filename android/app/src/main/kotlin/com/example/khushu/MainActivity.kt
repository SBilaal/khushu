package com.example.khushu

import android.app.KeyguardManager
import android.app.NotificationManager
import android.content.Intent
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONException
import org.json.JSONObject

/**
 * Focused Arrival: a Focused reminder's full-screen intent opens Arrival over
 * the lock screen. Only that launch shows over the lock screen; leaving
 * Arrival calls `release`, which stops showing over it and, if the phone is
 * still locked, steps back behind the lock so nothing else is reachable.
 */
class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        showOverLockScreenIfFocused(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        showOverLockScreenIfFocused(intent)
    }

    override fun onStop() {
        super.onStop()
        // Screen off or app left: the next wake shows the lock screen, not
        // Khushu'. Only a new Focused reminder shows over it again.
        setLockScreenFlags(false)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "khushu/lock_screen")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canUseFullScreenIntent" -> result.success(canUseFullScreenIntent())
                    "release" -> {
                        releaseLockScreen()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun canUseFullScreenIntent(): Boolean =
        // Granted at install below Android 14; from 14 the user decides.
        Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE ||
            getSystemService(NotificationManager::class.java).canUseFullScreenIntent()

    private fun showOverLockScreenIfFocused(intent: Intent?) {
        // The notification plugin's tap and full-screen intents carry this
        // action and the reminder's payload.
        if (intent?.action != "SELECT_NOTIFICATION") return
        val payload = intent.getStringExtra("payload") ?: return
        val focused = try {
            JSONObject(payload).optBoolean("focused", false)
        } catch (e: JSONException) {
            false
        }
        if (focused) setLockScreenFlags(true)
    }

    private fun releaseLockScreen() {
        val locked = getSystemService(KeyguardManager::class.java).isKeyguardLocked
        setLockScreenFlags(false)
        if (locked) moveTaskToBack(true)
    }

    private fun setLockScreenFlags(on: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(on)
            setTurnScreenOn(on)
        } else {
            @Suppress("DEPRECATION")
            val flags = android.view.WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                android.view.WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            if (on) window.addFlags(flags) else window.clearFlags(flags)
        }
    }
}
