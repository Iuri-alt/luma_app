import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:luma_app/models/album_dispositivo_model.dart';
import 'package:luma_app/models/musica_model.dart';
import 'package:luma_app/services/configuracoes_service.dart';
import 'package:luma_app/services/dispositivo_service.dart';
import 'package:luma_app/services/equalizador_service.dart';
import 'package:luma_app/services/musica_service.dart';
import 'package:luma_app/services/player_service.dart';

MusicaModel musicaFalsa(
  int id,
  String titulo, {
  int albumId = 1,
  String artista = 'Artista',
  String? caminho,
  int duracao = 180000,
  int tamanho = 1,
  int adicionadaEm = 0,
  bool ehMusica = true,
}) => MusicaModel(
  id: id,
  titulo: titulo,
  artista: artista,
  album: 'Álbum',
  caminho: caminho ?? '/$id.mp3',
  duracao: duracao,
  tamanho: tamanho,
  albumId: albumId,
  adicionadaEm: adicionadaEm,
  ehMusica: ehMusica,
);

class DispositivoServiceFalso extends DispositivoService {
  DispositivoServiceFalso({
    this.usos = const [],
    this.audio,
    this.lidas = const [],
  });

  final List<UsoArmazenamento> usos;
  final DetalhesAudio? audio;
  final escaneadas = <String>[];
  List<MusicaModel> lidas;

  @override
  Future<List<MusicaModel>> musicas() async => lidas;
  @override
  Future<List<AlbumDispositivoModel>> albuns() async => const [];
  @override
  Future<List<UsoArmazenamento>> armazenamentos() async => usos;
  @override
  Future<DetalhesAudio?> detalhes(String caminho) async => audio;
  @override
  Future<void> escanear(String caminho) async => escaneadas.add(caminho);
}

class MusicaServiceFalso extends MusicaService {
  MusicaServiceFalso({
    this.permitido = true,
    this.falhar = false,
    List<AlbumDispositivoModel>? albuns,
    List<MusicaModel>? musicas,
  }) : albuns =
           albuns ??
           [
             AlbumDispositivoModel(
               id: 1,
               nome: 'Abbey Road',
               artista: 'The Beatles',
               quantidadeMusicas: 1,
             ),
           ],
       musicas = musicas ?? [musicaFalsa(10, 'Come Together')];

  bool permitido;
  bool falhar;
  @override
  final List<AlbumDispositivoModel> albuns;
  // Lista nova a cada leitura, como no serviço de verdade
  @override
  List<MusicaModel> musicas;

  @override
  List<MusicaModel> get arquivos => musicas;

  @override
  Future<bool> garantirPermissao() async => permitido;

  // Simula a biblioteca terminando de ler as músicas de novo
  void avisarRecarga() => notifyListeners();

  @override
  Future<List<MusicaModel>> buscarMusicas() async => permitido ? musicas : [];

  @override
  Future<List<AlbumDispositivoModel>> buscarAlbuns() async {
    if (falhar) throw Exception('plugin falhou');
    return permitido ? albuns : [];
  }
}

class PlayerServiceFalso extends PlayerService {
  PlayerServiceFalso([ConfiguracoesService? configuracoes])
    : this._(configuracoes ?? ConfiguracoesService());

  PlayerServiceFalso._(this.configuracoesFalsas)
    : super(configuracoes: configuracoesFalsas);

  final ConfiguracoesService configuracoesFalsas;

  List<MusicaModel>? filaTocada;
  int? indiceTocado;
  MusicaModel? _atual;

  @override
  MusicaModel? get atual => _atual;

  @override
  bool get tocando => _atual != null;

  @override
  Stream<Duration> get posicao => const Stream.empty();

  Duration duracao = Duration.zero;
  final buscas = <Duration>[];

  @override
  Duration get duracaoAtual => duracao;

  @override
  Future<void> irPara(Duration posicao) async => buscas.add(posicao);

  @override
  Future<void> tocarFila(
    List<MusicaModel> fila,
    int indice, {
    bool autoPlay = true,
    Duration? posicaoInicial,
  }) async {
    filaTocada = fila;
    indiceTocado = indice;
    _atual = fila[indice];
    notifyListeners();
  }

  @override
  Future<void> alternarPlayPause() async {}

  @override
  Future<void> alternarRepetir() async {
    await configuracoesFalsas.definirRepetir(
      ModoRepetir.values[(repetir.index + 1) % ModoRepetir.values.length],
    );
    notifyListeners();
  }

  @override
  Future<void> alternarAleatorio() async {
    await configuracoesFalsas.definirAleatorio(!aleatorio);
    notifyListeners();
  }
}

class NativoFalso implements EqualizadorNativo {
  bool ligado = false;
  final ganhos = <int, double>{};
  int pedidosDeParametros = 0;

  @override
  Future<ParametrosEq> parametros() async {
    pedidosDeParametros++;
    return const ParametrosEq(
      frequencias: [60, 230, 910, 3600, 14000],
      minimo: -15,
      maximo: 15,
    );
  }

  @override
  Future<void> ligar(bool valor) async => ligado = valor;

  @override
  Future<void> definirGanho(int banda, double db) async => ganhos[banda] = db;
}

// AudioPlayer falso: só o que o PlayerService usa
class AudioPlayerFalso extends Fake implements AudioPlayer {
  final erros = StreamController<PlayerException>.broadcast();
  int pulos = 0;
  int plays = 0;
  final carregando = <Completer<void>>[];
  bool segurarCarga = false;
  bool falharCarga = false;
  final loops = <LoopMode>[];
  // Caminhos na ordem em que o player vai tocar
  List<String> caminhos = [];
  int? indiceInicialUsado;
  Duration? posicaoInicialUsada;

  @override
  Future<void> setLoopMode(LoopMode mode) async {
    loops.add(mode);
    modoAgora = mode;
  }


  @override
  Stream<PlayerException> get errorStream => erros.stream;
  @override
  Stream<int?> get currentIndexStream => const Stream.empty();
  final saltos = StreamController<PositionDiscontinuity>.broadcast();
  @override
  Stream<PositionDiscontinuity> get positionDiscontinuityStream =>
      saltos.stream;
  final estados = StreamController<PlayerState>.broadcast();
  @override
  Stream<PlayerState> get playerStateStream => estados.stream;
  bool tocandoAgora = false;
  @override
  bool get playing => tocandoAgora;
  int pausas = 0;
  @override
  Future<void> pause() async {
    pausas++;
    tocandoAgora = false;
  }
  ProcessingState estadoAgora = ProcessingState.ready;
  @override
  ProcessingState get processingState => estadoAgora;
  int? indiceAgora = 0;
  @override
  int? get currentIndex => indiceAgora;
  LoopMode modoAgora = LoopMode.off;
  @override
  LoopMode get loopMode => modoAgora;
  final buscas = <(Duration, int?)>[];
  @override
  Future<void> seek(Duration? position, {int? index}) async =>
      buscas.add((position ?? Duration.zero, index));
  @override
  Duration get position => Duration.zero;
  @override
  Stream<PlaybackEvent> get playbackEventStream => const Stream.empty();
  bool proximaExiste = true;
  @override
  bool get hasNext => proximaExiste;
  @override
  Future<void> seekToNext() async => pulos++;
  @override
  Future<void> play() async => plays++;
  @override
  Future<Duration?> setAudioSources(
    List<AudioSource> audioSources, {
    bool preload = true,
    int? initialIndex,
    Duration? initialPosition,
    ShuffleOrder? shuffleOrder,
  }) async {
    caminhos = audioSources.map(_caminho).toList();
    indiceInicialUsado = initialIndex;
    posicaoInicialUsada = initialPosition;
    if (falharCarga) {
      erros.add(PlayerException(1, 'não abre', initialIndex));
      throw PlayerException(1, 'não abre', initialIndex);
    }
    if (segurarCarga) {
      final c = Completer<void>();
      carregando.add(c);
      await c.future;
    }
    return null;
  }

  static String _caminho(AudioSource fonte) =>
      (fonte as UriAudioSource).uri.toFilePath();

  @override
  Future<void> insertAudioSource(int index, AudioSource audioSource) async =>
      caminhos.insert(index, _caminho(audioSource));
  @override
  Future<void> addAudioSources(List<AudioSource> audioSources) async =>
      caminhos.addAll(audioSources.map(_caminho));
  @override
  Future<void> removeAudioSourceAt(int index) async => caminhos.removeAt(index);
  @override
  Future<void> removeAudioSourceRange(int start, int end) async =>
      caminhos.removeRange(start, end);
  @override
  Future<void> moveAudioSource(int currentIndex, int newIndex) async =>
      caminhos.insert(newIndex, caminhos.removeAt(currentIndex));
  @override
  Stream<Duration> get positionStream => const Stream.empty();
  @override
  Duration? get duration => null;
  @override
  bool get hasPrevious => false;
  @override
  Future<void> dispose() async {}
}
