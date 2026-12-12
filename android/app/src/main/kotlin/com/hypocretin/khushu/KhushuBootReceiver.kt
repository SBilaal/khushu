package com.hypocretin.khushu

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * A reboot or an app update clears every alarm: this sets Strict locks and
 * silence windows again, and ends any silence whose time has passed. A
 * change of clock, date or time zone re-checks silence the same way, so it
 * never lasts longer than chosen.
 *
 * It is Direct Boot aware: before the first unlock only silence can run
 * (its state is in device-protected storage), so a window still ends on
 * time while the phone waits at its lock screen. Locks follow at unlock.
 */
class KhushuBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_LOCKED_BOOT_COMPLETED -> Silence.rearm(context)
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED -> {
                StrictLocks.rearm(context)
                Silence.rearm(context)
            }
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED -> Silence.rearm(context)
        }
    }
}
