package com.hypocretin.khushu

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.util.Log
import android.content.SharedPreferences
import android.os.Build
import android.os.SystemClock
import android.os.UserManager
import android.provider.Settings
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
 * alarm, [endNow], [rearm] or the overdue sweep, never by Dart replacing
 * the windows, so a restore cannot be lost. What happened is logged for Dart
 * ([pendingReports], then [acknowledgeReports] once saved).
 */
object Silence {
    private const val PREFS = "khushu_silence"
    private const val PREFS_MOVED = "khushu_silence_moved"
    private const val KEY_MOVED = "moved"
    private const val KEY_PENDING = "pending"
    private const val KEY_SESSIONS = "sessions"
    private const val KEY_REPORTS = "reports"
    private const val TAG = "KhushuSilence"
    const val ACTION_START = "com.hypocretin.khushu.SILENCE_START"
    const val ACTION_END = "com.hypocretin.khushu.SILENCE_END"
    /** An inexact twin of each end alarm: Android cancels every exact
     *  alarm when exact-alarm access is revoked, and this one survives. */
    const val ACTION_END_BACKUP = "com.hypocretin.khushu.SILENCE_END_BACKUP"
    const val EXTRA_ID = "id"

    private data class Window(val start: Long, val end: Long, val level: String)
    /**
     * A started window. [end] is wall-clock time, [endElapsed] the same
     * moment on the uptime clock of boot [boot]; see
     * [SilencePolicy.remaining].
     */
    private data class Session(
        val prior: Int,
        val applied: Int,
        val end: Long,
        val endElapsed: Long,
        val boot: Int,
    )

    /**
     * Kept in device-protected storage, which is readable before the first
     * unlock after a reboot, so a window can still end on time while the
     * phone waits at its lock screen. Data from before this moves over on
     * the first call made while unlocked.
     */
    private fun prefs(context: Context): SharedPreferences {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) {
            return context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        }
        val device = context.createDeviceProtectedStorageContext()
        val unlocked = context.getSystemService(UserManager::class.java).isUserUnlocked
        if (unlocked) {
            val marks = device.getSharedPreferences(PREFS_MOVED, Context.MODE_PRIVATE)
            if (!marks.getBoolean(KEY_MOVED, false) &&
                device.moveSharedPreferencesFrom(context, PREFS)
            ) {
                marks.edit().putBoolean(KEY_MOVED, true).commit()
            }
        }
        return device.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
    }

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
            it.toInt() to Session(
                s.getInt("prior"),
                s.getInt("applied"),
                s.getLong("end"),
                s.optLong("endElapsed", -1),
                s.optInt("boot", -1),
            )
        }
    }

    private fun storeSessions(context: Context, sessions: Map<Int, Session>) {
        val json = JSONObject()
        for ((id, s) in sessions) {
            json.put(
                id.toString(),
                JSONObject()
                    .put("prior", s.prior)
                    .put("applied", s.applied)
                    .put("end", s.end)
                    .put("endElapsed", s.endElapsed)
                    .put("boot", s.boot),
            )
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
        endOverdue(context)
        val active = sessions(context).keys
        val wanted = windows
            .filterKeys { it !in active }
            .mapValues { (_, w) -> Window(w.first, w.second, w.third) }
        for (id in pending(context).keys - wanted.keys) cancel(context, ACTION_START, id)
        storePending(context, wanted)
        for ((id, w) in wanted) setAlarm(context, ACTION_START, id, w.start)
    }

    /**
     * The windows holding the phone quiet now: id, end and level. A session
     * already past its end (its alarms were lost) is ended first.
     */
    @Synchronized
    fun active(context: Context): List<Map<String, Any>> {
        endOverdue(context)
        val now = System.currentTimeMillis()
        return sessions(context).map { (id, s) ->
            mapOf(
                "id" to id,
                "endMillis" to now + remaining(context, s),
                "level" to SilencePolicy.levelOf(s.applied),
            )
        }
    }

    /**
     * After a reboot, an update (both clear every alarm), or a change of
     * clock, date or time zone: a session whose time is up is ended now,
     * so the phone is never left silent; every other session's end, and
     * every start still to come, is set again. A start whose time has
     * passed fires straight away and is recorded as skipped (`late`).
     */
    @Synchronized
    fun rearm(context: Context) {
        val nowWall = System.currentTimeMillis()
        val nowElapsed = SystemClock.elapsedRealtime()
        val nowBoot = bootCount(context)
        for ((id, s) in sessions(context)) {
            val left = remaining(context, s)
            if (left <= 0) {
                end(context, id)
            } else {
                // Re-anchored on this boot and this clock.
                val renewed = Session(s.prior, s.applied, nowWall + left, nowElapsed + left, nowBoot)
                storeSessions(context, sessions(context) + (id to renewed))
                setEndAlarms(context, id, renewed.endElapsed)
            }
        }
        for ((id, w) in pending(context)) setAlarm(context, ACTION_START, id, w.start)
    }

    /** Ends every session whose time is up, whatever happened to its alarm. */
    private fun endOverdue(context: Context) {
        for ((id, s) in sessions(context)) {
            if (remaining(context, s) <= 0) end(context, id)
        }
    }

    private fun remaining(context: Context, s: Session): Long =
        SilencePolicy.remaining(
            s.end,
            s.endElapsed,
            s.boot,
            System.currentTimeMillis(),
            SystemClock.elapsedRealtime(),
            bootCount(context),
        )

    /** Android's boot count, or -1 where it cannot be read. */
    private fun bootCount(context: Context): Int =
        try {
            Settings.Global.getInt(context.contentResolver, Settings.Global.BOOT_COUNT)
        } catch (e: Exception) {
            -1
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
        if (SilencePolicy.startTooLate(window.start, now)) return report("skipped", "late")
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
                val left = window.end - now
                val session = Session(
                    decision.prior,
                    decision.level,
                    window.end,
                    SystemClock.elapsedRealtime() + left,
                    bootCount(context),
                )
                storeSessions(context, sessions(context) + (id to session))
                setEndAlarms(context, id, session.endElapsed)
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
        cancel(context, ACTION_END_BACKUP, id)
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

    /**
     * A session's end, on the uptime clock so a clock change cannot move
     * it: exact where allowed, and always an inexact twin that survives
     * exact-alarm access being revoked. Whichever fires first ends it.
     */
    private fun setEndAlarms(context: Context, id: Int, atElapsed: Long) {
        val alarms = context.getSystemService(AlarmManager::class.java)
        val backup = pendingIntent(context, ACTION_END_BACKUP, id, PendingIntent.FLAG_UPDATE_CURRENT)!!
        alarms.setAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME_WAKEUP, atElapsed, backup)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !alarms.canScheduleExactAlarms()) return
        try {
            alarms.setExactAndAllowWhileIdle(
                AlarmManager.ELAPSED_REALTIME_WAKEUP,
                atElapsed,
                pendingIntent(context, ACTION_END, id, PendingIntent.FLAG_UPDATE_CURRENT)!!,
            )
        } catch (e: SecurityException) {
            // Access was revoked between the check and the call; the
            // inexact twin still ends the session.
        }
    }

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
