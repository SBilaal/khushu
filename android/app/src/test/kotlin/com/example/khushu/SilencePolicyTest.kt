package com.example.khushu

import android.app.NotificationManager.INTERRUPTION_FILTER_ALARMS as ALARMS
import android.app.NotificationManager.INTERRUPTION_FILTER_ALL as ALL
import android.app.NotificationManager.INTERRUPTION_FILTER_NONE as NONE
import android.app.NotificationManager.INTERRUPTION_FILTER_PRIORITY as PRIORITY
import android.app.NotificationManager.INTERRUPTION_FILTER_UNKNOWN as UNKNOWN
import com.example.khushu.SilencePolicy.End
import com.example.khushu.SilencePolicy.Start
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
}
