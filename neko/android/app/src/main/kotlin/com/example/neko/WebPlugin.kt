package com.example.neko

import android.content.Context
import android.content.Intent
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class WebPlugin(private val context: Context) : NekoNativePlugin {
    override val id: String = "web"

    override fun handleMethod(call: MethodCall, result: MethodChannel.Result): Boolean {
        return when (call.method) {
            "openBrave" -> {
                val query = call.argument<String>("query")
                val bravePackage = "com.brave.browser"
                val launchIntent = context.packageManager.getLaunchIntentForPackage(bravePackage)
                
                if (launchIntent != null) {
                    if (query != null && query.isNotEmpty()) {
                        val searchIntent = Intent(Intent.ACTION_VIEW, android.net.Uri.parse("https://search.brave.com/search?q=$query"))
                        searchIntent.setPackage(bravePackage)
                        searchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        context.startActivity(searchIntent)
                    } else {
                        launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        context.startActivity(launchIntent)
                    }
                    result.success(true)
                } else {
                    // Fallback to default browser
                    val url = if (query != null && query.isNotEmpty()) "https://www.google.com/search?q=$query" else "https://www.google.com"
                    val intent = Intent(Intent.ACTION_VIEW, android.net.Uri.parse(url))
                    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    context.startActivity(intent)
                    result.success(false) // Success but used fallback
                }
                true
            }
            else -> false
        }
    }
}
