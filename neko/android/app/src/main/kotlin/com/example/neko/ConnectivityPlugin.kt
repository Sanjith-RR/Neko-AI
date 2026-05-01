package com.example.neko

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.net.wifi.WifiManager
import android.provider.Settings
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class ConnectivityPlugin(private val context: Context) : NekoNativePlugin {
    override val id: String = "connectivity"

    override fun handleMethod(call: MethodCall, result: MethodChannel.Result): Boolean {
        return when (call.method) {
            "toggleWifi" -> {
                val enabled = call.argument<Boolean>("enabled") ?: true
                val wifiManager = context.applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
                
                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.Q) {
                    // On Android 10+, we must use an intent to show the panel
                    val panelIntent = Intent(Settings.Panel.ACTION_WIFI)
                    panelIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    context.startActivity(panelIntent)
                    result.success(true)
                } else {
                    @Suppress("DEPRECATION")
                    wifiManager.isWifiEnabled = enabled
                    result.success(true)
                }
                true
            }
            "openDataSettings" -> {
                val intent = Intent(Settings.ACTION_DATA_ROAMING_SETTINGS)
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                context.startActivity(intent)
                result.success(true)
                true
            }
            else -> false
        }
    }
}
