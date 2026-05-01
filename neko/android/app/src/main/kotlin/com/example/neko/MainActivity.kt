package com.example.neko

import android.os.Bundle
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.example.neko/assistant"
    private val NOTIFICATION_CHANNEL = "com.example.neko/notifications"
    private var isAssistantMode = false
    private val registry = NativePluginRegistry()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        // Register Native Plugins
        registry.register(AlarmPlugin(this))
        registry.register(FlashlightPlugin(this))
        registry.register(WebPlugin(this))
        registry.register(ConnectivityPlugin(this))
        
        handleIntent(intent)
    }

    override fun onNewIntent(intent: android.content.Intent) {
        super.onNewIntent(intent)
        handleIntent(intent)
    }

    private fun handleIntent(intent: android.content.Intent?) {
        isAssistantMode = intent?.getBooleanExtra("assistant_mode", false) ?: false
        if (isAssistantMode) {
            flutterEngine?.dartExecutor?.binaryMessenger?.let {
                MethodChannel(it, CHANNEL).invokeMethod("onAssistantInvoked", null)
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getAssistantMode" -> result.success(isAssistantMode)
                "isNotificationServiceEnabled" -> {
                    val pkgName = packageName
                    val flat = android.provider.Settings.Secure.getString(contentResolver, "enabled_notification_listeners")
                    val enabled = flat?.contains(pkgName) == true
                    result.success(enabled)
                }
                "openNotificationSettings" -> {
                    val intent = Intent("android.settings.ACTION_NOTIFICATION_LISTENER_SETTINGS")
                    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    startActivity(intent)
                    result.success(true)
                }
                else -> registry.handleMethod(call, result)
            }
        }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, NOTIFICATION_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    NekoNotificationService.eventSink = events
                }
                override fun onCancel(arguments: Any?) {
                    NekoNotificationService.eventSink = null
                }
            }
        )
    }
}
