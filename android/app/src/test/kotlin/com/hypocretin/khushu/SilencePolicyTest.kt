package com.hypocretin.khushu

import android.app.NotificationManager.INTERRUPTION_FILTER_ALARMS as ALARMS
import android.app.NotificationManager.INTERRUPTION_FILTER_ALL as ALL
import android.app.NotificationManager.INTERRUPTION_FILTER_NONE as NONE
import android.app.NotificationManager.INTERRUPTION_FILTER_PRIORITY as PRIORITY
import android.app.NotificationManager.INTERRUPTION_FILTER_UNKNOWN as UNKNOWN
import com.hypocretin.khushu.SilencePolicy.End
import com.hypocretin.khushu.SilencePolicy.Start
import org.junit.Assert.assertEquals
import org.junit.Test

class SilencePolicyTest {
    @Test
    fun startCapturesWhatWasThereAndApplies() {
        assertEquals(Start.Apply(prior = ALL, level = PRIORITY), SilencePolicy.onStart(ALL, PRIORITY))
        assertEquals(Start.Apply(prior = PRIORITY, level = ALARMS), SilencePolicy.onStart(PRIORITY, ALARMS))
    }

    @Test
    fun neverLoosensAPhoneThatIsAlreadyAsQuietOrQuieter() {
        assertEquals(Start.Skip("alreadyQuiet"), SilencePolicy.onStart(PRIORITY, PRIORITY))
        assertEquals(Start.Skip("alreadyQuiet"), SilencePolicy.onStart(ALARMS, PRIORITY))
        assertEquals(Start.Skip("alreadyQuiet"), SilencePolicy.onStart(NONE, ALARMS))
    }

    @Test
    fun anUnreadableSettingIsLeftAlone() {
        assertEquals(Start.Skip("unreadable"), SilencePolicy.onStart(UNKNOWN, PRIORITY))
    }

    @Test
    fun endRestoresOnlyWhatKhushuSet() {
        assertEquals(End.Restore(ALL), SilencePolicy.onEnd(current = PRIORITY, applied = PRIORITY, prior = ALL))
        assertEquals(End.LeaveAlone, SilencePolicy.onEnd(current = ALL, applied = PRIORITY, prior = ALL))
        assertEquals(End.LeaveAlone, SilencePolicy.onEnd(current = ALARMS, applied = PRIORITY, prior = ALL))
    }

    @Test
    fun totalSilenceIsNeverRequested() {
        assertEquals(PRIORITY, SilencePolicy.filterFor("priority"))
        assertEquals(ALARMS, SilencePolicy.filterFor("alarms"))
        assertEquals(PRIORITY, SilencePolicy.filterFor("anything else"))
    }

    @Test
    fun aStartWithinTwoMinutesOfItsTimeStillHappens() {
        assertEquals(false, SilencePolicy.startTooLate(start = 0, now = 0))
        assertEquals(false, SilencePolicy.startTooLate(start = 0, now = 120_000))
        assertEquals(true, SilencePolicy.startTooLate(start = 0, now = 120_001))
    }

    @Test
    fun theClockBeingSetBackOrForwardNeverChangesHowLongSilenceLasts() {
        // Started at uptime 1 000 for 20 minutes, in boot 7.
        val end = 10_000_000L + 1_200_000
        val endElapsed = 1_000L + 1_200_000
        // Five minutes later the wall clock is set back an hour: 15 left.
        assertEquals(
            900_000L,
            SilencePolicy.remaining(end, endElapsed, 7, 10_000_000L + 300_000 - 3_600_000, 1_000L + 300_000, 7),
        )
        // Or forward an hour: still 15 left.
        assertEquals(
            900_000L,
            SilencePolicy.remaining(end, endElapsed, 7, 10_000_000L + 300_000 + 3_600_000, 1_000L + 300_000, 7),
        )
    }

    @Test
    fun afterARebootTheWallClockEndIsTheGuide() {
        val end = 10_000_000L + 1_200_000
        // Boot 8, uptime restarted; ten minutes of wall time have passed.
        assertEquals(600_000L, SilencePolicy.remaining(end, 1_201_000, 7, 10_000_000L + 600_000, 30_000, 8))
        // Boot count unreadable: the wall clock too.
        assertEquals(600_000L, SilencePolicy.remaining(end, 1_201_000, -1, 10_000_000L + 600_000, 30_000, -1))
    }
}
