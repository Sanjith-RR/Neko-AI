package com.example.neko

import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.content.Intent
import io.flutter.plugin.common.EventChannel

class NekoNotificationService : NotificationListenerService() {
    companion object {
        var eventSink: EventChannel.EventSink? = null
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        super.onNotificationPosted(sbn)
        sbn?.notification?.let { notification ->
            val extras = notification.extras
            val title = extras.getString("android.title")
            val text = extras.getCharSequence("android.text")?.toString()
            val packageName = sbn.packageName

            val data = mapOf(
                "title" to title,
                "text" to text,
                "packageName" to packageName,
                "postTime" to sbn.postTime
            )

            // Pass the notification data to Flutter
            eventSink?.success(data)
        }
    }
}
