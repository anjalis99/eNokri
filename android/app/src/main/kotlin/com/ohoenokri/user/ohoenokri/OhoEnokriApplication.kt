package com.ohoenokri.user

import android.app.Application
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.util.Log

class OhoEnokriApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return

        val manager = getSystemService(NotificationManager::class.java) ?: return
        val previous = manager.getNotificationChannel("oho_push_alerts")
        val alerts = NotificationChannel(
            ALERT_CHANNEL,
            "High Importance Notifications",
            previous?.importance ?: NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "This channel is used for important notifications."
            if (previous != null) {
                vibrationPattern = previous.vibrationPattern
                enableLights(previous.shouldShowLights())
                lightColor = previous.lightColor
                setSound(previous.sound, previous.audioAttributes)
            }
            enableVibration(previous?.shouldVibrate() ?: true)
            setShowBadge(false)
        }
        manager.createNotificationChannel(alerts)

        // A channel's badge setting is retained across upgrades. Move old
        // alerts with their original tap actions before retiring their channels.
        val legacyChannels = setOf(
            "oho_push_alerts",
            "high_importance_channel",
            "fcm_fallback_notification_channel",
            "miscellaneous",
        )
        val failedChannels = mutableSetOf<String>()
        for (entry in manager.activeNotifications) {
            val channel = entry.notification.channelId ?: continue
            if (channel !in legacyChannels) continue
            try {
                val alert = Notification.Builder.recoverBuilder(this, entry.notification)
                    .setChannelId(ALERT_CHANNEL)
                    .setNumber(0)
                    .setOnlyAlertOnce(true)
                    .build()
                manager.notify(entry.tag, entry.id, alert)
            } catch (error: RuntimeException) {
                failedChannels.add(channel)
                Log.w("OhoNotificationChannels", "Could not migrate a legacy alert", error)
            }
        }
        for (channel in legacyChannels - failedChannels - "miscellaneous") {
            manager.deleteNotificationChannel(channel)
        }
    }

    private companion object {
        const val ALERT_CHANNEL = "oho_alerts_no_badge"
    }
}
