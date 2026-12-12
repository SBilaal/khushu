package com.example.khushu

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.util.Log
import android.content.SharedPreferences
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject

/**
 * Silence windows on the Android side: Do Not Disturb held from a prayer's
 * action time for the chosen minutes, then put back.
 *
 * Dart sends the windows still to start ([replacePending]). Each start and
 * each end is an exact alarm handled by [SilenceReceiver], even when
 * Khushu's process is gone. A started window becomes a session holding the
 * setting from before it; a session is only ever ended by its own end
 * alarm, [endNow] or [rearm], never by Dart replacing the windows, so a
 * restore cannot be lost. What happened is logged for Dart
 * ([pendingReports], then [acknowledgeReports] once saved).
 */
object Silence {
    private const val PREFS = "khushu_silence"
    private const val KEY_PENDING = "pending"
    private const val KEY_SESSIONS = "sessions"
    private const val KEY_REPORTS = "reports"
    private const val TAG = "KhushuSilence"
    const val ACTION_START = "com.example.khushu.SILENCE_START"
    const val ACTION_END = "com.example.khushu.SILENCE_END"
    const val EXTRA_ID = "id"

    private data class Window(val start: Long, val end: Long, val level: String)
    private data class Session(val prior: Int, val applied: Int, val end: Long)

    private fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun notifications(context: Context) =
        context.getSystemService(NotificationManager::class.java)

    @Synchronized
    fun accessGranted(context: Context): Boolean =
        notifications(context).isNotificationPolicyAccessGranted

    // --- storage -----------------------------------------------------------

    private fun pending(context: Context): Map<Int, Window> {
        val json = JSONObject(prefs(context).getString(KEY_PENDING, "{}")!!)
        return json.keys().asSequence().associate {
            val w = json.getJSONObject(it)
            it.toInt() to Window(w.getLong("start"), w.getLong("end"), w.getString("level"))
        }
    }

    private fun storePending(context: Context, windows: Map<Int, Window>) {
        val json = JSONObject()
        for ((id, w) in windows) {
            json.put(id.toString(), JSONObject().put("start", w.start).put("end", w.end).put("level", w.level))
        }
        prefs(context).edit().putString(KEY_PENDING, json.toString()).commit()
    }

    private fun sessions(context: Context): Map<Int, Session> {
        val json = JSONObject(prefs(context).getString(KEY_SESSIONS, "{}")!!)
        return json.keys().asSequence().associate {
            val s = json.getJSONObject(it)
            it.toInt() to Session(s.getInt("prior"), s.getInt("applied"), s.getLong("end"))
        }
    }

    private fun storeSessions(context: Context, sessions: Map<Int, Session>) {
        val json = JSONObject()
        for ((id, s) in sessions) {
            json.put(id.toString(), JSONObject().put("prior", s.prior).put("applied", s.applied).put("end", s.end))
        }
        prefs(context).edit().putString(KEY_SESSIONS, json.toString()).commit()
    }

    // --- planning ----------------------------------------------------------

    /**
     * Makes [windows] the complete set still to start. Starts no longer
     * wanted are cancelled; a window already started is left to end.
     */
    @Synchronized
    fun replacePending(context: Context, windows: Map<Int, Triple<Long, Long, String>>) {
        val active = sessions(context).keys
        val wanted = windows
            .filterKeys { it !in active }
            .mapValues { (_, w) -> Window(w.first, w.second, w.third) }
        for (id in pending(context).keys - wanted.keys) cancel(context, ACTION_START, id)
        storePending(context, wanted)
        for ((id, w) in wanted) setAlarm(context, ACTION_START, id, w.start)
    }

    /** The windows holding the phone quiet now: id, end and level. */
    @Synchronized
    fun active(context: Context): List<Map<String, Any>> =
        sessions(context).map { (id, s) ->
            mapOf("id" to id, "endMillis" to s.end, "level" to SilencePolicy.levelOf(s.applied))
        }

    /**
     * After a reboot or update, which clear every alarm: a session whose
     * end has passed is ended now, so the phone is never left silent; the
     * rest, and the starts still to come, are set again. A start missed
     * while the phone was off is dropped.
     */
    @Synchronized
    fun rearm(context: Context) {
        val now = System.currentTimeMillis()
        for ((id, s) in sessions(context)) {
            if (s.end <= now) end(context, id) else setAlarm(context, ACTION_END, id, s.end)
        }
        val (future, _) = pending(context).entries.partition { it.value.start > now }
        storePending(context, future.associate { it.key to it.value })
        for ((id, w) in future) setAlarm(context, ACTION_START, id, w.start)
    }

    // --- the window's start and end ----------------------------------------

    /** Window [id]'s start alarm. Repeated or late starts change nothing. */
    @Synchronized
    fun start(context: Context, id: Int) {
        val window = pending(context)[id] ?: return
        storePending(context, pending(context) - id)
        if (id in sessions(context)) return
        val now = System.currentTimeMillis()
        fun report(outcome: String, reason: String? = null) =
            log(context, id, "start", now, outcome, reason)

        Log.i(TAG, "start $id: current=${notifications(context).currentInterruptionFilter}")
        if (now >= window.end) return report("skipped", "ended")
        if (!accessGranted(context)) return report("skipped", "noAccess")
        val nm = notifications(context)
        when (val decision = SilencePolicy.onStart(nm.currentInterruptionFilter, SilencePolicy.filterFor(window.level))) {
            is SilencePolicy.Start.Skip -> report("skipped", decision.reason)
            is SilencePolicy.Start.Apply -> {
                try {
                    nm.setInterruptionFilter(decision.level)
                } catch (e: SecurityException) {
                    return report("failed", "notPermitted")
                }
                // The session and its end alarm are kept before the read
                // back: some phones (HyperOS) apply the change a moment
                // later, and a setting applied late must still be put back.
                // The end restores only if the setting is still ours.
                storeSessions(context, sessions(context) + (id to Session(decision.prior, decision.level, window.end)))
                setAlarm(context, ACTION_END, id, window.end)
                // Read back: only a setting the phone shows counts as applied.
                val confirmed = readBack { nm.currentInterruptionFilter == decision.level }
                Log.i(TAG, "start $id: prior=${decision.prior} applied=${decision.level} confirmed=$confirmed")
                if (confirmed) report("applied") else report("failed", "notApplied")
            }
        }
    }

    /** Ends session [id]: puts back the earlier setting if it is still ours. */
    @Synchronized
    fun end(context: Context, id: Int) {
        val session = sessions(context)[id] ?: return
        storeSessions(context, sessions(context) - id)
        cancel(context, ACTION_END, id)
        val now = System.currentTimeMillis()
        if (!accessGranted(context)) {
            return log(context, id, "end", now, "failed", "noAccess")
        }
        val nm = notifications(context)
        when (val decision = SilencePolicy.onEnd(nm.currentInterruptionFilter, session.applied, session.prior)) {
            is SilencePolicy.End.Restore -> {
                try {
                    nm.setInterruptionFilter(decision.prior)
                } catch (e: SecurityException) {
                    return log(context, id, "end", now, "failed", "notPermitted")
                }
                Log.i(TAG, "end $id: restored ${decision.prior}")
                log(context, id, "end", now, "restored")
            }
            SilencePolicy.End.LeaveAlone -> {
                Log.i(TAG, "end $id: left alone")
                log(context, id, "end", now, "leftAlone", "changedByUser")
            }
        }
    }

    fun endNow(context: Context, id: Int) = end(context, id)

    /** Polls [check] for up to two seconds while the phone catches up. */
    private fun readBack(check: () -> Boolean): Boolean {
        repeat(20) {
            if (check()) return true
            Thread.sleep(100)
        }
        return check()
    }

    // --- alarms ------------------------------------------------------------

    private fun setAlarm(context: Context, action: String, id: Int, at: Long) {
        val alarms = context.getSystemService(AlarmManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !alarms.canScheduleExactAlarms()) return
        try {
            alarms.setExactAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                at,
                pendingIntent(context, action, id, PendingIntent.FLAG_UPDATE_CURRENT)!!,
            )
        } catch (e: SecurityException) {
            // Access was revoked between the check and the call.
        }
    }

    private fun cancel(context: Context, action: String, id: Int) {
        val existing = pendingIntent(context, action, id, PendingIntent.FLAG_NO_CREATE) ?: return
        context.getSystemService(AlarmManager::class.java).cancel(existing)
        existing.cancel()
    }

    /** The action keeps a window's start and end alarms apart. */
    private fun pendingIntent(context: Context, action: String, id: Int, flag: Int): PendingIntent? =
        PendingIntent.getBroadcast(
            context,
            id,
            Intent(context, SilenceReceiver::class.java).setAction(action).putExtra(EXTRA_ID, id),
            flag or PendingIntent.FLAG_IMMUTABLE,
        )

    // --- the report log ----------------------------------------------------

    private fun reports(context: Context) = JSONArray(prefs(context).getString(KEY_REPORTS, "[]"))

    private fun log(context: Context, id: Int, phase: String, at: Long, outcome: String, reason: String? = null) {
        val log = reports(context)
        log.put(
            JSONObject()
                .put("id", id)
                .put("phase", phase)
                .put("atMillis", at)
                .put("outcome", outcome)
                .put("reason", reason ?: JSONObject.NULL),
        )
        prefs(context).edit().putString(KEY_REPORTS, log.toString()).commit()
    }

    /** Every logged start and end, oldest first. Reading removes nothing. */
    @Synchronized
    fun pendingReports(context: Context): List<Map<String, Any?>> {
        val log = reports(context)
        return (0 until log.length()).map { i ->
            val e = log.getJSONObject(i)
            mapOf(
                "id" to e.getInt("id"),
                "phase" to e.getString("phase"),
                "atMillis" to e.getLong("atMillis"),
                "outcome" to e.getString("outcome"),
                "reason" to if (e.isNull("reason")) null else e.getString("reason"),
            )
        }
    }

    /** Drops the reports Dart has saved, keyed `id:phase`. */
    @Synchronized
    fun acknowledgeReports(context: Context, keys: Set<String>) {
        val log = reports(context)
        val kept = JSONArray()
        for (i in 0 until log.length()) {
            val e = log.getJSONObject(i)
            if ("${e.getInt("id")}:${e.getString("phase")}" !in keys) kept.put(e)
        }
        prefs(context).edit().putString(KEY_REPORTS, kept.toString()).commit()
    }
}
