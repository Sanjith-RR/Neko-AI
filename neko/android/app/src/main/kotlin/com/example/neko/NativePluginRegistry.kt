package com.example.neko

import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class NativePluginRegistry {
    private val plugins = mutableMapOf<String, NekoNativePlugin>()

    fun register(plugin: NekoNativePlugin) {
        plugins[plugin.id] = plugin
    }

    fun handleMethod(call: MethodCall, result: MethodChannel.Result) {
        // Try all plugins until one handles it
        for (plugin in plugins.values) {
            if (plugin.handleMethod(call, result)) {
                return
            }
        }
        result.notImplemented()
    }
}
