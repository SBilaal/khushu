package com.example.khushu

import android.app.NotificationManager

/**
 * The rules for a silence window's start and end, kept free of Android
 * calls so they can be tested on their own. Filters are Android's
 * Do Not Disturb interruption filters.
 */
object SilencePolicy {
    sealed interface Start {
        /** Nothing is changed; the window is recorded as skipped. */
        data class Skip(val reason: String) : Start

        /** Apply [level], remembering [prior] to put back at the end. */
        data class Apply(val prior: Int, val level: Int) : Start
    }

    sealed interface End {
        /** Put [prior] back: the phone is still as Khushu' left it. */
        data class Restore(val prior: Int) : End

        /** The person changed Do Not Disturb during the window. */
        data object LeaveAlone : End
    }

    /** The filter for a level Dart asked for. Total silence is never used. */
    fun filterFor(level: String): Int = when (level) {
        "alarms" -> NotificationManager.INTERRUPTION_FILTER_ALARMS
        else -> NotificationManager.INTERRUPTION_FILTER_PRIORITY
    }

    fun levelOf(filter: Int): String =
        if (filter == NotificationManager.INTERRUPTION_FILTER_ALARMS) "alarms" else "priority"

    /** How quiet a filter is; higher is quieter, -1 when it cannot be read. */
    fun quietness(filter: Int): Int = when (filter) {
        NotificationManager.INTERRUPTION_FILTER_ALL -> 0
        NotificationManager.INTERRUPTION_FILTER_PRIORITY -> 1
        NotificationManager.INTERRUPTION_FILTER_ALARMS -> 2
        NotificationManager.INTERRUPTION_FILTER_NONE -> 3
        else -> -1
    }

    /** Never loosen: a phone already as quiet or quieter is left as it is. */
    fun onStart(current: Int, requested: Int): Start = when {
        quietness(current) < 0 -> Start.Skip("unreadable")
        quietness(current) >= quietness(requested) -> Start.Skip("alreadyQuiet")
        else -> Start.Apply(prior = current, level = requested)
    }

    /** Restore only what Khushu' owns. */
    fun onEnd(current: Int, applied: Int, prior: Int): End =
        if (current == applied) End.Restore(prior) else End.LeaveAlone
}
