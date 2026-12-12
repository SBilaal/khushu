package com.hypocretin.khushu

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** A silence window's start or end alarm, run without Flutter. */
class SilenceReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra(Silence.EXTRA_ID, -1)
        if (id == -1) return
        // Off the main thread: the start may wait briefly to read back.
        val result = goAsync()
        Thread {
            try {
                when (intent.action) {
                    Silence.ACTION_START -> Silence.start(context, id)
                    Silence.ACTION_END, Silence.ACTION_END_BACKUP -> Silence.end(context, id)
                }
            } finally {
                result.finish()
            }
        }.start()
    }
}
