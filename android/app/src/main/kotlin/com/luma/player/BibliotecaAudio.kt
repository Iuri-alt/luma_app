package com.luma.player

import android.content.ContentUris
import android.content.Context
import android.database.Cursor
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.util.Size
import java.io.ByteArrayOutputStream

// Lê músicas, álbuns e capas do MediaStore, o índice de mídia do Android.
// Precisa da permissão de áudio e deve rodar fora da thread principal.
class BibliotecaAudio(context: Context) {
    private val resolver = context.contentResolver

    fun musicas(): List<Map<String, Any?>> = ler(
        MUSICAS,
        arrayOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.ALBUM,
            MediaStore.Audio.Media.ALBUM_ID,
            MediaStore.Audio.Media.DATA,
            MediaStore.Audio.Media.DURATION,
            MediaStore.Audio.Media.SIZE,
            MediaStore.Audio.Media.DATE_ADDED,
            MediaStore.Audio.Media.IS_MUSIC,
        ),
        MediaStore.Audio.Media.DEFAULT_SORT_ORDER,
    ) {
        // A ordem dos índices é a da lista de colunas acima
        mapOf(
            "id" to it.getLong(0),
            "titulo" to it.getString(1),
            "artista" to it.getString(2),
            "album" to it.getString(3),
            "albumId" to it.longOuNulo(4),
            "caminho" to it.getString(5),
            "duracao" to it.longOuNulo(6),
            "tamanho" to it.longOuNulo(7),
            "adicionadaEm" to it.longOuNulo(8),
            "ehMusica" to (it.getInt(9) != 0),
        )
    }

    fun albuns(): List<Map<String, Any?>> = ler(
        ALBUNS,
        arrayOf(
            MediaStore.Audio.Albums._ID,
            MediaStore.Audio.Albums.ALBUM,
            MediaStore.Audio.Albums.ARTIST,
            MediaStore.Audio.Albums.NUMBER_OF_SONGS,
        ),
        MediaStore.Audio.Albums.DEFAULT_SORT_ORDER,
    ) {
        mapOf(
            "id" to it.getLong(0),
            "nome" to it.getString(1),
            "artista" to it.getString(2),
            "quantidade" to it.getInt(3),
        )
    }

    // Bytes da imagem, ou null se o arquivo não tiver capa
    fun capa(id: Long, deAlbum: Boolean, tamanho: Int): ByteArray? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val uri = ContentUris.withAppendedId(if (deAlbum) ALBUNS else MUSICAS, id)
            val imagem = resolver.loadThumbnail(uri, Size(tamanho, tamanho), null)
            ByteArrayOutputStream().use {
                imagem.compress(Bitmap.CompressFormat.JPEG, 100, it)
                imagem.recycle()
                it.toByteArray()
            }
        } else {
            capaDoArquivo(id, deAlbum)
        }

    // Antes do Android 10 não há loadThumbnail: lê a capa de dentro do arquivo
    // da música, ou da primeira música do álbum
    private fun capaDoArquivo(id: Long, deAlbum: Boolean): ByteArray? {
        val coluna =
            if (deAlbum) MediaStore.Audio.Media.ALBUM_ID else MediaStore.Audio.Media._ID
        val caminho = resolver.query(
            MUSICAS,
            arrayOf(MediaStore.Audio.Media.DATA),
            "$coluna = ?",
            arrayOf(id.toString()),
            null,
        )?.use { if (it.moveToFirst()) it.getString(0) else null } ?: return null
        val leitor = MediaMetadataRetriever()
        try {
            leitor.setDataSource(caminho)
            return leitor.embeddedPicture
        } finally {
            leitor.release()
        }
    }

    private fun <T> ler(
        uri: Uri,
        colunas: Array<String>,
        ordem: String,
        converter: (Cursor) -> T,
    ): List<T> = resolver.query(uri, colunas, null, null, ordem)?.use { cursor ->
        buildList { while (cursor.moveToNext()) add(converter(cursor)) }
    } ?: emptyList()

    private fun Cursor.longOuNulo(indice: Int): Long? =
        if (isNull(indice)) null else getLong(indice)

    private companion object {
        val MUSICAS: Uri = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        val ALBUNS: Uri = MediaStore.Audio.Albums.EXTERNAL_CONTENT_URI
    }
}
