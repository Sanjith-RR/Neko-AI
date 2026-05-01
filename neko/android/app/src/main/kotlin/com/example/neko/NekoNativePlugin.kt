package com.example.neko

import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

interface NekoNativePlugin {
    val id: String
    fun handleMethod(call: MethodCall, result: MethodChannel.Result): Boolean
}
