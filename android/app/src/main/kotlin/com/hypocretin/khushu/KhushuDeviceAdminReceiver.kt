package com.hypocretin.khushu

import android.app.admin.DeviceAdminReceiver
import android.content.ComponentName
import android.content.Context

/**
 * Khushu's Device Admin, which holds only the force-lock policy
 * (`res/xml/khushu_device_admin.xml`). The user turns it on from Android's
 * own screen and can turn it off in Settings at any time; Strict then
 * disarms. Never rename this class: Android disables an admin whose
 * receiver name changes in an update.
 */
class KhushuDeviceAdminReceiver : DeviceAdminReceiver() {
    companion object {
        fun component(context: Context) =
            ComponentName(context, KhushuDeviceAdminReceiver::class.java)
    }
}
