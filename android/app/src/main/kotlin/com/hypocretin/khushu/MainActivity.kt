package com.hypocretin.khushu

import android.app.AppOpsManager
import android.app.KeyguardManager
import android.app.NotificationManager
import android.app.admin.DevicePolicyManager
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.os.Process
import android.os.SystemClock
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONException
import org.json.JSONObject

/**
 * The `khushu/device` channel: what this phone allows for reminders (full
 * screen, maker background limits), the settings that change it, and
 * Strict Arrival's Device Admin and locks (`StrictLocks`).
 *
 * Focused Arrival: a Focused reminder's full-screen intent opens Arrival over
 * the lock screen. Only that launch shows over the lock screen; leaving
 * Arrival calls `release`, which stops showing over it and, if the phone is
 * still locked, steps back behind the lock so nothing else is reachable.
 */
class MainActivity : FlutterActivity() {
    private companion object {
        const val MIUI_OP_SHOW_WHEN_LOCKED = 10020
        const val MIUI_OP_BACKGROUND_START_ACTIVITY = 10021
        const val MIUI_OP_AUTO_START = 10008
        const val FOCUSED_LAUNCH_GRACE_MS = 5_000L
    }

    private var focusedLaunchAt = Long.MIN_VALUE / 2

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        showOverLockScreenIfFocused(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        showOverLockScreenIfFocused(intent)
    }

    override fun onStop() {
        super.onStop()
        // Screen off or app left: the next wake shows the lock screen, not
        // Khushu'. Only a new Focused reminder shows over it again. A stop
        // queued by the screen going off can land just after a Focused
        // launch; clearing then would hide the Arrival it just showed.
        if (SystemClock.elapsedRealtime() - focusedLaunchAt > FOCUSED_LAUNCH_GRACE_MS) {
            setLockScreenFlags(false)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "khushu/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canUseFullScreenIntent" -> result.success(canUseFullScreenIntent())
                    "fullScreenBlockedByMaker" -> result.success(fullScreenBlockedByMaker())
                    "backgroundLimits" -> result.success(backgroundLimits())
                    "openBackgroundSettings" -> {
                        openBackgroundSettings(call.arguments as? String)
                        result.success(null)
                    }
                    "openFullScreenSettings" -> {
                        openFullScreenSettings()
                        result.success(null)
                    }
                    "release" -> {
                        releaseLockScreen()
                        result.success(null)
                    }
                    // Strict Arrival (ticket 07).
                    "deviceAdminActive" -> result.success(deviceAdminActive())
                    "requestDeviceAdmin" -> {
                        requestDeviceAdmin()
                        result.success(null)
                    }
                    "removeDeviceAdmin" -> {
                        policy().removeActiveAdmin(KhushuDeviceAdminReceiver.component(this))
                        result.success(null)
                    }
                    "scheduleStrictLocks" -> {
                        val locks = (call.arguments as List<*>).associate {
                            val lock = it as Map<*, *>
                            (lock["id"] as Number).toInt() to (lock["atMillis"] as Number).toLong()
                        }
                        StrictLocks.replaceAll(this, locks)
                        result.success(null)
                    }
                    "silenceAccess" -> result.success(Silence.accessGranted(this))
                    "openSilenceAccessSettings" -> {
                        startFirst(listOf(Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)))
                        result.success(null)
                    }
                    "scheduleSilenceWindows" -> {
                        val windows = (call.arguments as List<*>).associate {
                            val w = it as Map<*, *>
                            (w["id"] as Number).toInt() to Triple(
                                (w["startMillis"] as Number).toLong(),
                                (w["endMillis"] as Number).toLong(),
                                w["level"] as String,
                            )
                        }
                        Silence.replacePending(this, windows)
                        result.success(null)
                    }
                    "activeSilenceWindows" -> result.success(Silence.active(this))
                    "endSilenceNow" -> {
                        Silence.endNow(this, (call.arguments as Number).toInt())
                        result.success(null)
                    }
                    "pendingSilenceReports" -> result.success(Silence.pendingReports(this))
                    "acknowledgeSilenceReports" -> {
                        Silence.acknowledgeReports(this, (call.arguments as List<*>).map { it as String }.toSet())
                        result.success(null)
                    }
                    "pendingStrictLockAttempts" ->
                        result.success(StrictLocks.pendingAttempts(this))
                    "acknowledgeStrictLockAttempts" -> {
                        val ids = (call.arguments as List<*>).map { (it as Number).toInt() }
                        StrictLocks.acknowledgeAttempts(this, ids.toSet())
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun policy() = getSystemService(DevicePolicyManager::class.java)

    private fun deviceAdminActive() =
        policy().isAdminActive(KhushuDeviceAdminReceiver.component(this))

    /**
     * Opens Android's own screen where the user turns Khushu' on as a Device
     * Admin. The app cannot turn itself on; returning to it re-reads the
     * state.
     */
    private fun requestDeviceAdmin() {
        startFirst(
            listOf(
                Intent(DevicePolicyManager.ACTION_ADD_DEVICE_ADMIN)
                    .putExtra(
                        DevicePolicyManager.EXTRA_DEVICE_ADMIN,
                        KhushuDeviceAdminReceiver.component(this),
                    )
                    .putExtra(
                        DevicePolicyManager.EXTRA_ADD_EXPLANATION,
                        "Khushu' uses this only to lock the screen at the prayer " +
                            "times you arm Strict Arrival for. It never sees your " +
                            "PIN, pattern or fingerprint.",
                    ),
            ),
        )
    }

    /**
     * Whether a full-screen intent can actually open Arrival over the lock
     * screen. Android grants it at install below 14; from 14 the user
     * decides. Xiaomi (MIUI/HyperOS) adds its own "Show on lock screen" and
     * "Open new windows while running in the background" permissions, which
     * block the takeover even when Android allows it.
     */
    private fun canUseFullScreenIntent(): Boolean {
        val android = Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE ||
            getSystemService(NotificationManager::class.java).canUseFullScreenIntent()
        return android && (!isXiaomi() ||
            (miuiOpAllowed(MIUI_OP_SHOW_WHEN_LOCKED) &&
                miuiOpAllowed(MIUI_OP_BACKGROUND_START_ACTIVITY)))
    }

    /**
     * True when Xiaomi's own "Show on lock screen" or "Open new windows
     * while running in the background" is what blocks the takeover, so the
     * app can name those switches rather than Android's.
     */
    private fun fullScreenBlockedByMaker(): Boolean =
        isXiaomi() && !(miuiOpAllowed(MIUI_OP_SHOW_WHEN_LOCKED) &&
            miuiOpAllowed(MIUI_OP_BACKGROUND_START_ACTIVITY))

    /** Opens the setting that [canUseFullScreenIntent] found switched off. */
    private fun openFullScreenSettings() {
        val miui = Intent("miui.intent.action.APP_PERM_EDITOR")
            .setClassName(
                "com.miui.securitycenter",
                "com.miui.permcenter.permissions.PermissionsEditorActivity",
            )
            .putExtra("extra_pkgname", packageName)
        val android = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            Intent(
                Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT,
                Uri.parse("package:$packageName"),
            )
        } else {
            Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.parse("package:$packageName"),
            )
        }
        startFirst(if (isXiaomi()) listOf(miui, android) else listOf(android))
    }

    /**
     * Xiaomi restrictions that hold or drop reminders (ticket 05.5): battery
     * saver other than "No restrictions" freezes the app with the screen off
     * and holds its alarms; Autostart off stops a dead process being started
     * for one. Names match Dart's `BackgroundLimit`.
     */
    private fun backgroundLimits(): List<String> {
        if (!isXiaomi()) return emptyList()
        val power = getSystemService(PowerManager::class.java)
        return buildList {
            if (!power.isIgnoringBatteryOptimizations(packageName)) add("batterySaver")
            if (!miuiOpAllowed(MIUI_OP_AUTO_START)) add("autostartOff")
        }
    }

    private fun openBackgroundSettings(limit: String?) {
        val xiaomi = when (limit) {
            "batterySaver" -> Intent()
                .setClassName(
                    "com.miui.powerkeeper",
                    "com.miui.powerkeeper.ui.HiddenAppsConfigActivity",
                )
                .putExtra("package_name", packageName)
                .putExtra("package_label", applicationInfo.loadLabel(packageManager))
            "autostartOff" -> Intent()
                .setClassName(
                    "com.miui.securitycenter",
                    "com.miui.permcenter.autostart.AutoStartManagementActivity",
                )
            else -> null
        }
        startFirst(
            listOfNotNull(
                xiaomi,
                Intent(
                    Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                    Uri.parse("package:$packageName"),
                ),
            ),
        )
    }

    private fun startFirst(intents: List<Intent>) {
        for (intent in intents) {
            try {
                startActivity(intent)
                return
            } catch (e: ActivityNotFoundException) {
                // Try the next one.
            } catch (e: SecurityException) {
                // Not exported on this build; try the next one.
            }
        }
    }

    private fun isXiaomi(): Boolean =
        Build.MANUFACTURER.equals("Xiaomi", ignoreCase = true)

    /** Reads a MIUI-only app op; unknown or unreadable counts as allowed. */
    private fun miuiOpAllowed(op: Int): Boolean = try {
        val appOps = getSystemService(AppOpsManager::class.java)
        val check = AppOpsManager::class.java.getMethod(
            "checkOpNoThrow",
            Int::class.javaPrimitiveType,
            Int::class.javaPrimitiveType,
            String::class.java,
        )
        check.invoke(appOps, op, Process.myUid(), packageName) ==
            AppOpsManager.MODE_ALLOWED
    } catch (e: Exception) {
        true
    }

    private fun showOverLockScreenIfFocused(intent: Intent?) {
        // The notification plugin's tap and full-screen intents carry this
        // action and the reminder's payload.
        if (intent?.action != "SELECT_NOTIFICATION") return
        val payload = intent.getStringExtra("payload") ?: return
        val focused = try {
            JSONObject(payload).optBoolean("focused", false)
        } catch (e: JSONException) {
            false
        }
        if (!focused) return
        focusedLaunchAt = SystemClock.elapsedRealtime()
        setLockScreenFlags(true)
    }

    private fun releaseLockScreen() {
        val locked = getSystemService(KeyguardManager::class.java).isKeyguardLocked
        setLockScreenFlags(false)
        if (locked) moveTaskToBack(true)
    }

    private fun setLockScreenFlags(on: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(on)
            setTurnScreenOn(on)
        } else {
            @Suppress("DEPRECATION")
            val flags = android.view.WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                android.view.WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            if (on) window.addFlags(flags) else window.clearFlags(flags)
        }
    }
}
