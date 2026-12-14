package com.luma.player

import android.content.Intent
import android.os.Bundle
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine

// Subclasse documentada pelo audio_service (README: "make your own activity
// class a subclass of AudioServiceActivity"). Liga o TaskRemovedService junto
// com o app e registra o canal do DispositivoService.
class MainActivity : AudioServiceActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        startService(Intent(this, TaskRemovedService::class.java))
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        DispositivoCanal(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
    }
}
