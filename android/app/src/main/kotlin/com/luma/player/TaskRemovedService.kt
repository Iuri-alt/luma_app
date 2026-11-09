package com.luma.player

import android.app.Service
import android.content.Intent
import android.os.IBinder
import com.ryanheise.audioservice.AudioServicePlugin
import io.flutter.plugin.common.MethodChannel

// Serviço sentinela: existe só pra saber quando o usuário remove o app dos
// recentes. O AudioService do plugin audio_service não pode ser subclassado
// (ele vincula pela classe fixa dele mesmo, trocar quebra o bind), então
// esse serviço separado avisa o Flutter por MethodChannel pra pausar a
// música, em vez de deixar tocando pra sempre em segundo plano.
class TaskRemovedService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onTaskRemoved(rootIntent: Intent?) {
        super.onTaskRemoved(rootIntent)
        val engine = AudioServicePlugin.getFlutterEngine(applicationContext)
        MethodChannel(engine.dartExecutor.binaryMessenger, CANAL)
            .invokeMethod("appRemovidoDosRecentes", null)
        stopSelf()
    }

    companion object {
        const val CANAL = "com.luma.player/ciclo_vida"
    }
}
