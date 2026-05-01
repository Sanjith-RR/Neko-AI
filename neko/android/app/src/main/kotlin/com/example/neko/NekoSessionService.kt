package com.example.neko

import android.content.Intent
import android.os.Bundle
import android.service.voice.VoiceInteractionSession
import android.service.voice.VoiceInteractionSessionService

class NekoSessionService : VoiceInteractionSessionService() {
    override fun onNewSession(bundle: Bundle?): VoiceInteractionSession {
        return NekoSession(this)
    }
}

class NekoSession(context: android.content.Context) : VoiceInteractionSession(context) {
    override fun onPrepareShow(bundle: Bundle?, flags: Int) {
        super.onPrepareShow(bundle, flags)
        val inflater = context.getSystemService(android.content.Context.LAYOUT_INFLATER_SERVICE) as android.view.LayoutInflater
        setContentView(inflater.inflate(android.R.layout.list_content, null))
    }

    override fun onShow(bundle: Bundle?, flags: Int) {
        super.onShow(bundle, flags)
        // When assistant is triggered, launch MainActivity with special flags
        val intent = Intent(context, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            putExtra("assistant_mode", true)
        }
        context.startActivity(intent)
        finish() // Close the assistant session immediately as we handle it in MainActivity
    }
}
