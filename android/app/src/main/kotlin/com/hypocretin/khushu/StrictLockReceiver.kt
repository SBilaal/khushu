package com.hypocretin.khushu

import android.app.KeyguardManager
import android.app.NotificationManager
import android.app.admin.DevicePolicyManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper

/**
 * Runs when a Strict lock is due, started by Android from its exact alarm
 * with no Flutter engine. Checks again that Strict may lock right now, then
 * calls Device Admin's lockNow() and logs only what it can observe.
 */
class StrictLockReceiver : BroadcastReceiver() {
    private companion object {
        /** A lock this late was held by the system; locking now would
         * surprise the user mid-use, so it is skipped and logged. */
        const val LATE_MS = 2 * 60_000L

        /** How long to wait before asking whether the phone locked. */
        const val OBSERVE_MS = 1_500L
    }

    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra(StrictLocks.EXTRA_ID, -1)
        val at = intent.getLongExtra(StrictLocks.EXTRA_AT, 0L)
        if (id == -1) return
        StrictLocks.forget(context, id)
        val now = System.currentTimeMillis()
        fun log(outcome: String, reason: String? = null) =
            StrictLocks.logAttempt(context, id, at, now, outcome, reason)

        val policy = context.getSystemService(DevicePolicyManager::class.java)
        val keyguard = context.getSystemService(KeyguardManager::class.java)
        val notificationsOn = Build.VERSION.SDK_INT < Build.VERSION_CODES.N ||
            context.getSystemService(NotificationManager::class.java)
                .areNotificationsEnabled()

        // Things can change between the app's last check and now.
        val refused = when {
            now - at > LATE_MS -> "late"
            !policy.isAdminActive(KhushuDeviceAdminReceiver.component(context)) ->
                "deviceAdminOff"
            !notificationsOn -> "notificationsOff"
            else -> null
        }
        if (refused != null) return log("failed", refused)
        if (keyguard.isKeyguardLocked) return log("alreadyLocked")

        try {
            policy.lockNow()
        } catch (e: SecurityException) {
            return log("failed", "notPermitted")
        }

        // lockNow() returns nothing, so look a moment later. Without a
        // screen lock the phone only sleeps, which cannot be called locked.
        val pending = goAsync()
        Handler(Looper.getMainLooper()).postDelayed({
            log(if (keyguard.isKeyguardLocked) "locked" else "unconfirmed")
            pending.finish()
        }, OBSERVE_MS)
    }
}
