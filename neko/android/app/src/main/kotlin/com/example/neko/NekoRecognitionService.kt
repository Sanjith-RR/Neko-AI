package com.example.neko

import android.speech.RecognitionService
import android.content.Intent
import android.os.Bundle

class NekoRecognitionService : RecognitionService() {
    override fun onStartListening(intent: Intent?, listener: Callback?) {
        // Implementation for starting listening
    }

    override fun onCancel(listener: Callback?) {
        // Implementation for canceling listening
    }

    override fun onStopListening(listener: Callback?) {
        // Implementation for stopping listening
    }
}
