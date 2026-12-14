import 'dart:math' as math;

import '../models/album_dispositivo_model.dart';
import '../models/musica_model.dart';
import '../models/pasta_model.dart';
import '../services/configuracoes_service.dart' show OrdemBiblioteca;
import '../services/dispositivo_service.dart' show DetalhesAudio;

// 3:42, 12:05 ou 1:02:03
String formatarDuracao(Duration duracao) {
  String dois(int n) => n.toString().padLeft(2, '0');
  final horas = duracao.inHours;
  final minutos = duracao.inMinutes % 60;
  final segundos = dois(duracao.inSeconds % 60);
  return horas > 0
      ? '$horas:${dois(minutos)}:$segundos'
      : '$minutos:$segundos';
}

// '1 faixa', '12 faixas'
String contar(int n, String singular, [String? plural]) =>
    '$n ${n == 1 ? singular : plural ?? '${singular}s'}';

const _acentos = {
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'é': 'e',
  'ê': 'e',
  'è': 'e',
  'ë': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ç': 'c',
  'ñ': 'n',
};

// Minúsculas e sem acentos, para busca e ordenação
String normalizarTexto(String texto) {
  final buffer = StringBuffer();
  for (final letra in texto.toLowerCase().split('')) {
    buffer.write(_acentos[letra] ?? letra);
  }
  return buffer.toString();
}

// Reencontra as músicas salvas no aparelho: pelo id, senão pelos metadados.
// Refs não encontradas continuam salvas, mas não aparecem.
({List<MusicaModel> encontradas, List<MusicaRef> refsAtualizadas})
resolverMusicas(List<MusicaRef> refs, List<MusicaModel> doAparelho) {
  final porId = {for (final m in doAparelho) m.id: m};
  final encontradas = <MusicaModel>[];
  final refsAtualizadas = <MusicaRef>[];
  for (final ref in refs) {
    var musica = porId[ref.id];
    if (musica == null) {
      for (final m in doAparelho) {
        if (m.titulo == ref.titulo &&
            m.artista == ref.artista &&
            m.duracao == ref.duracao) {
          musica = m;
          break;
        }
      }
    }
    if (musica == null) {
      refsAtualizadas.add(ref);
    } else {
      encontradas.add(musica);
      refsAtualizadas.add(MusicaRef.deMusica(musica));
    }
  }
  return (encontradas: encontradas, refsAtualizadas: refsAtualizadas);
}

// Recalcula a quantidade de cada álbum só com músicas (sem toques/áudios)
// e tira os álbuns que ficaram vazios
List<AlbumDispositivoModel> ajustarContagemAlbuns(
  List<AlbumDispositivoModel> albuns,
  List<MusicaModel> musicas,
) {
  final contagem = <int, int>{};
  for (final m in musicas) {
    final id = m.albumId;
    if (id != null) contagem[id] = (contagem[id] ?? 0) + 1;
  }
  return [
    for (final a in albuns)
      if ((contagem[a.id] ?? 0) > 0)
        AlbumDispositivoModel(
          id: a.id,
          nome: a.nome,
          artista: a.artista,
          quantidadeMusicas: contagem[a.id]!,
        ),
  ];
}

// Tamanho em bytes para texto curto (vírgula decimal)
String formatarTamanho(int bytes) {
  const unidades = ['KB', 'MB', 'GB'];
  if (bytes < 1024) return '$bytes B';
  var valor = bytes / 1024;
  var i = 0;
  while (valor >= 1024 && i < unidades.length - 1) {
    valor /= 1024;
    i++;
  }
  return '${valor.toStringAsFixed(1).replaceAll('.', ',')} ${unidades[i]}';
}

// =========================
// EQ — predefinições
// =========================
// Curvas em dB nas frequências de referência (Hz). Bandas de outros
// aparelhos recebem o valor interpolado na escala logarítmica.
const _frequenciasReferencia = [60.0, 230.0, 910.0, 3600.0, 14000.0];
const _curvasEq = {
  'Normal': [0.0, 0.0, 0.0, 0.0, 0.0],
  'Grave': [6.0, 4.0, 0.0, 0.0, 0.0],
  'Agudo': [0.0, 0.0, 0.0, 4.0, 6.0],
  'Vocal': [-2.0, 0.0, 4.0, 3.0, 0.0],
  'Rock': [5.0, 2.0, -2.0, 2.0, 5.0],
  'Pop': [-1.0, 2.0, 4.0, 2.0, -1.0],
};
final presetsEq = _curvasEq.keys.toList();

List<double> ganhosDoPreset(
  String preset,
  List<double> frequencias,
  double minimo,
  double maximo,
) {
  final curva = _curvasEq[preset] ?? _curvasEq['Normal']!;
  final logRef = _frequenciasReferencia.map(math.log).toList();
  double valorEm(double frequencia) {
    final x = math.log(frequencia);
    if (x <= logRef.first) return curva.first;
    if (x >= logRef.last) return curva.last;
    for (var i = 0; i < logRef.length - 1; i++) {
      if (x <= logRef[i + 1]) {
        final t = (x - logRef[i]) / (logRef[i + 1] - logRef[i]);
        return curva[i] + (curva[i + 1] - curva[i]) * t;
      }
    }
    return curva.last;
  }

  return [
    for (final f in frequencias) valorEm(f).clamp(minimo, maximo).toDouble(),
  ];
}

// 60 -> '60 Hz', 3600 -> '3,6 kHz', 14000 -> '14 kHz'
String formatarFrequencia(double hz) {
  if (hz < 1000) return '${hz.round()} Hz';
  final khz = hz / 1000;
  final texto = khz == khz.roundToDouble()
      ? khz.round().toString()
      : khz.toStringAsFixed(1).replaceAll('.', ',');
  return '$texto kHz';
}

// =========================
// FORMATO DO ARQUIVO
// =========================
const formatosConhecidos = ['FLAC', 'MP3', 'ALAC', 'AAC', 'OGG', 'WAV'];

// kbps médio, calculado pelo tamanho do arquivo (0 = desconhecido)
int bitrateMedio(MusicaModel m) =>
    m.duracao <= 0 ? 0 : (m.tamanho * 8 / m.duracao).round();

String formatoDe(MusicaModel m) {
  final ponto = m.caminho.lastIndexOf('.');
  if (ponto < 0) return '';
  final extensao = m.caminho.substring(ponto + 1).toUpperCase();
  return switch (extensao) {
    // M4A guarda AAC ou ALAC. AAC não passa de ~320 kbps; ALAC fica bem acima
    'M4A' || 'MP4' || 'M4B' => bitrateMedio(m) > 500 ? 'ALAC' : 'AAC',
    'OPUS' || 'OGA' => 'OGG',
    'WAVE' => 'WAV',
    _ => extensao,
  };
}

// 'FLAC · 24-bit / 96 kHz' ou 'MP3 · 320 kbps'
String descreverTecnica(MusicaModel m, [DetalhesAudio? detalhes]) {
  final formato = formatoDe(m);
  final taxa = detalhes?.taxaAmostragem;
  if (const ['FLAC', 'ALAC', 'WAV'].contains(formato) && taxa != null) {
    final bits = detalhes?.bits;
    return '$formato · ${bits == null ? '' : '$bits-bit / '}'
        '${formatarFrequencia(taxa.toDouble())}';
  }
  final kbps = ((detalhes?.bitrate ?? 0) / 1000).round();
  final valor = kbps > 0 ? kbps : bitrateMedio(m);
  return [formato, if (valor > 0) '$valor kbps']
      .where((p) => p.isNotEmpty)
      .join(' · ');
}

// =========================
// ORDEM DA BIBLIOTECA
// =========================
List<MusicaModel> ordenarMusicas(
  List<MusicaModel> musicas,
  OrdemBiblioteca ordem,
) {
  int porTitulo(MusicaModel a, MusicaModel b) =>
      normalizarTexto(a.titulo).compareTo(normalizarTexto(b.titulo));
  return List.of(musicas)..sort((a, b) {
    final c = switch (ordem) {
      OrdemBiblioteca.recentes => b.adicionadaEm.compareTo(a.adicionadaEm),
      OrdemBiblioteca.nome => 0,
      OrdemBiblioteca.artista => normalizarTexto(
        a.artista,
      ).compareTo(normalizarTexto(b.artista)),
    };
    return c != 0 ? c : porTitulo(a, b);
  });
}

// Junta por chave mantendo a ordem em que cada grupo aparece
Map<K, List<MusicaModel>> agruparMusicas<K>(
  List<MusicaModel> musicas,
  K Function(MusicaModel) chave,
) {
  final grupos = <K, List<MusicaModel>>{};
  for (final m in musicas) {
    grupos.putIfAbsent(chave(m), () => []).add(m);
  }
  return grupos;
}

// Iniciais grandes da capa sem imagem: 'Linhas Retas' -> 'LR', 'Grade 12' -> '12'
String siglaDe(String nome) {
  final palavras = nome.trim().split(RegExp(r'\s+'));
  final numero = palavras.where((p) => RegExp(r'^\d{1,3}$').hasMatch(p));
  if (numero.isNotEmpty) return numero.first;
  final letras = palavras
      .map((p) => p.replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), ''))
      .where((p) => p.isNotEmpty)
      .take(2)
      .map((p) => String.fromCharCode(p.runes.first).toUpperCase())
      .join();
  return letras.isEmpty ? '?' : letras;
}

// 'Último scan: ontem'
String descreverScan(DateTime? quando, DateTime agora) {
  if (quando == null) return 'Nunca escaneado';
  final dias = DateTime(
    agora.year,
    agora.month,
    agora.day,
  ).difference(DateTime(quando.year, quando.month, quando.day)).inDays;
  return switch (dias) {
    <= 0 => 'Último scan: hoje',
    1 => 'Último scan: ontem',
    _ => 'Último scan: há $dias dias',
  };
}
