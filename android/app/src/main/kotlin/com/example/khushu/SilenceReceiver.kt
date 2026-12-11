package com.example.khushu

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** A silence window's start or end alarm, run without Flutter. */
class SilenceReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra(Silence.EXTRA_ID, -1)
        if (id == -1) return
        when (intent.action) {
            Silence.ACTION_START -> Silence.start(context, id)
            Silence.ACTION_END -> Silence.end(context, id)
        }
    }
}
