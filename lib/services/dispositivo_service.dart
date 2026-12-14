import 'package:flutter/services.dart';

import '../models/album_dispositivo_model.dart';
import '../models/musica_model.dart';

// Espaço de um volume do aparelho (memória interna ou cartão SD)
class UsoArmazenamento {
  const UsoArmazenamento({
    required this.raiz,
    required this.total,
    required this.livre,
    required this.removivel,
  });

  final String raiz;
  final int total;
  final int livre;
  final bool removivel;

  int get usado => total - livre;
  double get fracao => total == 0 ? 0 : usado / total;
}

// Lido de dentro do arquivo de áudio; cada campo pode faltar
class DetalhesAudio {
  const DetalhesAudio({this.taxaAmostragem, this.bits, this.bitrate, this.ano});

  final int? taxaAmostragem;
  final int? bits;
  final int? bitrate;
  final String? ano;
}

// O que só o Android sabe responder (ver DispositivoCanal.kt).
// Fora do Android, ou se algo falhar, devolve vazio em vez de erro. A exceção
// são musicas e albuns: lá o erro sobe, para uma falha não parecer biblioteca
// vazia.
class DispositivoService {
  const DispositivoService();

  static const _canal = MethodChannel('com.luma.player/dispositivo');

  // Nível da API do Android (33 = Android 13), 0 fora dele
  Future<int> versaoAndroid() async {
    try {
      return await _canal.invokeMethod<int>('versaoAndroid') ?? 0;
    } catch (_) {
      return 0;
    }
  }

  // Todos os áudios que o Android conhece, inclusive toques e gravações
  Future<List<MusicaModel>> musicas() async {
    final lista = await _canal.invokeListMethod<Map<Object?, Object?>>(
      'musicas',
    );
    return [
      for (final m in lista ?? const <Map<Object?, Object?>>[])
        // Sem caminho não há o que tocar
        if (m['caminho'] case final String caminho)
          MusicaModel(
            id: m['id']! as int,
            titulo: _ouPadrao(m['titulo'], caminho.split('/').last),
            artista: _ouPadrao(m['artista'], _semArtista),
            album: _ouPadrao(m['album'], _semAlbum),
            caminho: caminho,
            duracao: m['duracao'] as int? ?? 0,
            tamanho: m['tamanho'] as int? ?? 0,
            albumId: m['albumId'] as int?,
            adicionadaEm: m['adicionadaEm'] as int? ?? 0,
            ehMusica: m['ehMusica']! as bool,
          ),
    ];
  }

  Future<List<AlbumDispositivoModel>> albuns() async {
    final lista = await _canal.invokeListMethod<Map<Object?, Object?>>(
      'albuns',
    );
    return [
      for (final m in lista ?? const <Map<Object?, Object?>>[])
        AlbumDispositivoModel(
          id: m['id']! as int,
          nome: _ouPadrao(m['nome'], _semAlbum),
          artista: _ouPadrao(m['artista'], _semArtista),
          quantidadeMusicas: m['quantidade']! as int,
        ),
    ];
  }

  // Imagem da capa da música ou do álbum, null se não houver
  Future<Uint8List?> capa(
    int id, {
    required bool deAlbum,
    required int tamanho,
  }) async {
    try {
      final bytes = await _canal.invokeMethod<Uint8List>('capa', {
        'id': id,
        'deAlbum': deAlbum,
        'tamanho': tamanho,
      });
      return bytes == null || bytes.isEmpty ? null : bytes;
    } catch (_) {
      return null;
    }
  }

  static const _semArtista = 'Artista Desconhecido';
  static const _semAlbum = 'Álbum Desconhecido';

  // Valor vazio ou '<unknown>' (padrão do Android) vira o texto padrão
  static String _ouPadrao(Object? valor, String padrao) =>
      valor is String && valor.trim().isNotEmpty && valor != '<unknown>'
      ? valor
      : padrao;

  Future<List<UsoArmazenamento>> armazenamentos() async {
    try {
      final lista = await _canal.invokeListMethod<Map<Object?, Object?>>(
        'armazenamentos',
      );
      return [
        for (final m in lista ?? const <Map<Object?, Object?>>[])
          UsoArmazenamento(
            raiz: m['raiz']! as String,
            total: m['total']! as int,
            livre: m['livre']! as int,
            removivel: m['removivel']! as bool,
          ),
      ];
    } catch (_) {
      return [];
    }
  }

  Future<DetalhesAudio?> detalhes(String caminho) async {
    try {
      final m = await _canal.invokeMapMethod<String, Object?>('detalhes', {
        'caminho': caminho,
      });
      if (m == null) return null;
      return DetalhesAudio(
        taxaAmostragem: m['taxa'] as int?,
        bits: m['bits'] as int?,
        bitrate: m['bitrate'] as int?,
        ano: m['ano'] as String?,
      );
    } catch (_) {
      return null;
    }
  }

  // Pede para o Android procurar arquivos novos nesta pasta e nas de dentro
  Future<void> escanear(String caminho) async {
    try {
      await _canal
          .invokeMethod<void>('escanear', {'caminho': caminho})
          .timeout(const Duration(seconds: 60));
    } catch (_) {
      // Pasta que falha ou demora demais não impede as outras
    }
  }
}
