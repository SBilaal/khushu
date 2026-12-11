package com.example.khushu

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * A reboot or an app update clears every alarm: this sets Strict locks and
 * silence windows again, and ends any silence whose time has passed.
 */
class KhushuBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED -> {
                StrictLocks.rearm(context)
                Silence.rearm(context)
            }
        }
    }
}
