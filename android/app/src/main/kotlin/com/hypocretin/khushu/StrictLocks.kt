package com.hypocretin.khushu

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject

/**
 * Strict Arrival's locks on the Android side.
 *
 * Dart sends the complete set of locks it wants ([replaceAll]); each is an
 * exact alarm whose [PendingIntent] starts [StrictLockReceiver], even when
 * Khushu's process is gone. The set is also kept in SharedPreferences, so
 * the locks can be set again after a reboot or an app update, which clear
 * every alarm ([rearm]).
 *
 * What happens when a lock is due is logged here ([logAttempt]) and handed
 * to Dart the next time the app runs ([pendingAttempts], then
 * [acknowledgeAttempts] once saved). Everything runs on
 * the main thread, so reads and writes never interleave.
 */
object StrictLocks {
    private const val PREFS = "khushu_strict_locks"
    private const val KEY_LOCKS = "locks"
    private const val KEY_ATTEMPTS = "attempts"
    const val EXTRA_ID = "id"
    const val EXTRA_AT = "atMillis"

    private fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    /** The locks waiting to happen: id → time in epoch milliseconds. */
    private fun stored(context: Context): Map<Int, Long> {
        val json = JSONObject(prefs(context).getString(KEY_LOCKS, "{}")!!)
        return json.keys().asSequence().associate { it.toInt() to json.getLong(it) }
    }

    private fun store(context: Context, locks: Map<Int, Long>) {
        val json = JSONObject()
        for ((id, at) in locks) json.put(id.toString(), at)
        prefs(context).edit().putString(KEY_LOCKS, json.toString()).commit()
    }

    /** Makes [locks] the complete set: new ones are set, others cancelled. */
    fun replaceAll(context: Context, locks: Map<Int, Long>) {
        for (id in stored(context).keys - locks.keys) cancelAlarm(context, id)
        store(context, locks)
        for ((id, at) in locks) setAlarm(context, id, at)
    }

    /**
     * After a reboot or update: sets the stored locks again. One that came
     * due while the phone was off is dropped without an attempt, so the app
     * shows it as requested with nothing recorded, never as made.
     */
    fun rearm(context: Context) {
        val now = System.currentTimeMillis()
        val (future, missed) = stored(context).entries.partition { it.value > now }
        if (missed.isNotEmpty()) store(context, future.associate { it.key to it.value })
        for ((id, at) in future) setAlarm(context, id, at)
    }

    /** The lock [id] is due; it no longer needs to be set again. */
    fun forget(context: Context, id: Int) {
        store(context, stored(context) - id)
    }

    /**
     * Sets an exact alarm, or nothing at all: without exact-alarm access
     * there is no approximate fallback (Dart disarms Strict instead).
     */
    private fun setAlarm(context: Context, id: Int, at: Long) {
        val alarms = context.getSystemService(AlarmManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
            !alarms.canScheduleExactAlarms()
        ) return
        try {
            alarms.setExactAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                at,
                pendingIntent(context, id, at, PendingIntent.FLAG_UPDATE_CURRENT)!!,
            )
        } catch (e: SecurityException) {
            // Access was revoked between the check and the call.
        }
    }

    private fun cancelAlarm(context: Context, id: Int) {
        val existing = pendingIntent(context, id, 0, PendingIntent.FLAG_NO_CREATE) ?: return
        context.getSystemService(AlarmManager::class.java).cancel(existing)
        existing.cancel()
    }

    /**
     * The sealed instruction Android keeps until the alarm: "start
     * [StrictLockReceiver] with this lock". The request code makes each
     * lock's PendingIntent distinct, so one can be replaced or cancelled.
     */
    private fun pendingIntent(context: Context, id: Int, at: Long, flag: Int): PendingIntent? =
        PendingIntent.getBroadcast(
            context,
            id,
            Intent(context, StrictLockReceiver::class.java)
                .putExtra(EXTRA_ID, id)
                .putExtra(EXTRA_AT, at),
            flag or PendingIntent.FLAG_IMMUTABLE,
        )

    /** Adds what the phone saw when lock [id], due at [at], came due. */
    fun logAttempt(
        context: Context,
        id: Int,
        at: Long,
        attemptedAt: Long,
        outcome: String,
        reason: String? = null,
    ) {
        val log = attemptLog(context)
        log.put(
            JSONObject()
                .put("id", id)
                .put("atMillis", at)
                .put("attemptedAtMillis", attemptedAt)
                .put("outcome", outcome)
                .put("reason", reason ?: JSONObject.NULL),
        )
        prefs(context).edit().putString(KEY_ATTEMPTS, log.toString()).commit()
    }

    private fun attemptLog(context: Context) =
        JSONArray(prefs(context).getString(KEY_ATTEMPTS, "[]"))

    /**
     * Every logged attempt, oldest first. Reading removes nothing: Dart
     * saves them, then [acknowledgeAttempts]. If the app dies in between,
     * the same attempts are read again, and saving one twice is harmless.
     */
    fun pendingAttempts(context: Context): List<Map<String, Any?>> {
        val log = attemptLog(context)
        return (0 until log.length()).map { i ->
            val entry = log.getJSONObject(i)
            mapOf(
                "id" to entry.getInt("id"),
                "atMillis" to entry.getLong("atMillis"),
                "attemptedAtMillis" to entry.getLong("attemptedAtMillis"),
                "outcome" to entry.getString("outcome"),
                "reason" to if (entry.isNull("reason")) null else entry.getString("reason"),
            )
        }
    }

    /**
     * Drops the attempts for [ids], which Dart has saved. Attempts logged
     * since Dart read the log stay for the next read.
     */
    fun acknowledgeAttempts(context: Context, ids: Set<Int>) {
        val log = attemptLog(context)
        val kept = JSONArray()
        for (i in 0 until log.length()) {
            val entry = log.getJSONObject(i)
            if (entry.getInt("id") !in ids) kept.put(entry)
        }
        prefs(context).edit().putString(KEY_ATTEMPTS, kept.toString()).commit()
    }
}
