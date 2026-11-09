package com.luma.player

import android.content.Intent
import android.os.Bundle
import com.ryanheise.audioservice.AudioServiceActivity

// Subclasse documentada pelo audio_service (README: "make your own activity
// class a subclass of AudioServiceActivity"). Só serve pra ligar o
// TaskRemovedService junto com o app.
class MainActivity : AudioServiceActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        startService(Intent(this, TaskRemovedService::class.java))
    }
}
