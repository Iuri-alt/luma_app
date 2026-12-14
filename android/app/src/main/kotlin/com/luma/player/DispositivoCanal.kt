package com.luma.player

import android.content.Context
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMetadataRetriever
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.StatFs
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

// Responde o DispositivoService do Flutter: músicas, álbuns e capas, espaço dos
// volumes, dados técnicos de uma faixa e pedido de scan. O Flutter só aceita
// respostas na thread principal.
class DispositivoCanal(
    private val context: Context,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {
    private val principal = Handler(Looper.getMainLooper())
    private val trabalho = Executors.newSingleThreadExecutor()
    // Separado para uma lista cheia de capas não segurar o resto
    private val trabalhoCapas = Executors.newFixedThreadPool(4)
    private val biblioteca = BibliotecaAudio(context)
    private val canal = MethodChannel(messenger, CANAL)

    init {
        canal.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "versaoAndroid" -> result.success(Build.VERSION.SDK_INT)
            "musicas" -> emSegundoPlano(result) { biblioteca.musicas() }
            "albuns" -> emSegundoPlano(result) { biblioteca.albuns() }
            "capa" -> {
                val id = call.argument<Number>("id")!!.toLong()
                val deAlbum = call.argument<Boolean>("deAlbum")!!
                val tamanho = call.argument<Int>("tamanho")!!
                emSegundoPlano(result, trabalhoCapas) { biblioteca.capa(id, deAlbum, tamanho) }
            }
            "armazenamentos" -> emSegundoPlano(result) { armazenamentos() }
            "detalhes" -> {
                val caminho = call.argument<String>("caminho")!!
                emSegundoPlano(result) { detalhes(caminho) }
            }
            "escanear" -> {
                val caminho = call.argument<String>("caminho")!!
                MediaScannerConnection.scanFile(context, arrayOf(caminho), null) { _, _ ->
                    principal.post { result.success(null) }
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun emSegundoPlano(
        result: MethodChannel.Result,
        executor: ExecutorService = trabalho,
        tarefa: () -> Any?,
    ) {
        executor.execute {
            try {
                val resposta = tarefa()
                principal.post { result.success(resposta) }
            } catch (e: Exception) {
                principal.post { result.error("falha", e.message, null) }
            }
        }
    }

    // getExternalFilesDirs devolve uma pasta do app em cada volume; a raiz do
    // volume é o que vem antes de /Android
    private fun armazenamentos(): List<Map<String, Any>> =
        context.getExternalFilesDirs(null).filterNotNull().map { pasta ->
            val uso = StatFs(pasta.path)
            mapOf(
                "raiz" to pasta.path.substringBefore("/Android/"),
                "total" to uso.totalBytes,
                "livre" to uso.availableBytes,
                "removivel" to Environment.isExternalStorageRemovable(pasta),
            )
        }

    private fun detalhes(caminho: String): Map<String, Any?> {
        val dados = HashMap<String, Any?>()
        val extrator = MediaExtractor()
        try {
            extrator.setDataSource(caminho)
            if (extrator.trackCount > 0) {
                val formato = extrator.getTrackFormat(0)
                dados["taxa"] = formato.inteiro(MediaFormat.KEY_SAMPLE_RATE)
                dados["bits"] = formato.inteiro("bits-per-sample")
                dados["bitrate"] = formato.inteiro(MediaFormat.KEY_BIT_RATE)
            }
        } finally {
            extrator.release()
        }
        val leitor = MediaMetadataRetriever()
        try {
            leitor.setDataSource(caminho)
            dados["ano"] = leitor.extractMetadata(MediaMetadataRetriever.METADATA_KEY_YEAR)
            if (dados["bitrate"] == null) {
                dados["bitrate"] = leitor
                    .extractMetadata(MediaMetadataRetriever.METADATA_KEY_BITRATE)
                    ?.toIntOrNull()
            }
        } finally {
            leitor.release()
        }
        return dados
    }

    private fun MediaFormat.inteiro(chave: String): Int? =
        if (containsKey(chave)) getInteger(chave) else null

    companion object {
        const val CANAL = "com.luma.player/dispositivo"
    }
}
