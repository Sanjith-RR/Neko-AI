package com.example.neko

import android.content.Intent
import android.provider.AlarmClock
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import android.content.Context

class AlarmPlugin(private val context: Context) : NekoNativePlugin {
    override val id: String = "alarm"

    override fun handleMethod(call: MethodCall, result: MethodChannel.Result): Boolean {
        if (call.method == "setAlarm") {
            val hour = call.argument<Int>("hour") ?: 0
            val minute = call.argument<Int>("minute") ?: 0
            val message = call.argument<String>("message") ?: "Neko Alarm"
            
            val intent = Intent(AlarmClock.ACTION_SET_ALARM).apply {
                putExtra(AlarmClock.EXTRA_HOUR, hour)
                putExtra(AlarmClock.EXTRA_MINUTES, minute)
                putExtra(AlarmClock.EXTRA_MESSAGE, message)
                putExtra(AlarmClock.EXTRA_SKIP_UI, true)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            result.success(true)
            return true
        }
        return false
    }
}
