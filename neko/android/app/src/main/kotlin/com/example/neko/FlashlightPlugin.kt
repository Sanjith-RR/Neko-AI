package com.example.neko

import android.content.Context
import android.hardware.camera2.CameraManager
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class FlashlightPlugin(private val context: Context) : NekoNativePlugin {
    override val id: String = "flashlight"

    override fun handleMethod(call: MethodCall, result: MethodChannel.Result): Boolean {
        if (call.method == "toggleFlashlight") {
            val status = call.argument<Boolean>("status") ?: false
            try {
                val cameraManager = context.getSystemService(Context.CAMERA_SERVICE) as CameraManager
                val cameraId = cameraManager.cameraIdList[0]
                cameraManager.setTorchMode(cameraId, status)
                result.success(true)
            } catch (e: Exception) {
                result.error("FLASHLIGHT_ERROR", e.message, null)
            }
            return true
        }
        return false
    }
}
