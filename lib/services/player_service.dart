import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/musica_model.dart';
import 'configuracoes_service.dart';

// Toca a fila atual. A ordem de _fila é sempre a ordem em que as músicas vão
// tocar: o aleatório embaralha a própria lista em vez de usar o do just_audio,
// para a tela Fila mostrar (e deixar arrastar) o que vem a seguir de verdade.
class PlayerService extends ChangeNotifier {
  static const mensagemErro = 'Não foi possível tocar esta música';

  // Chaves usadas para lembrar o que estava tocando ao reabrir o app
  // (o serviço é encerrado quando o app é removido dos recentes, ver
  // LumaAudioService.kt, então o áudio para mas o estado precisa sobreviver)
  static const _chaveFilaIds = 'luma_fila_ids';
  static const _chaveFilaIndice = 'luma_fila_indice';
  static const _chaveFilaPosicaoMs = 'luma_fila_posicao_ms';

  PlayerService({
    AudioPlayer? player,
    this._criarPlayer,
    required this._configuracoes,
    this.aoPrepararAudio,
  }) : _playerInjetado = player;

  final AudioPlayer? _playerInjetado;
  final AudioPlayer Function()? _criarPlayer;
  final ConfiguracoesService _configuracoes;
  // Chamado depois que a fila carrega (o EQ só fica pronto aí)
  final Future<void> Function()? aoPrepararAudio;
  AudioPlayer? _playerCriado;
  final _erros = StreamController<String>.broadcast();
  final List<StreamSubscription<dynamic>> _inscricoes = [];

  List<MusicaModel> _fila = [];
  // Ordem antes de embaralhar, para desfazer quando o aleatório desliga
  List<MusicaModel> _ordemOriginal = [];
  final _sorteio = Random();
  int? _indice;
  bool _tocando = false;
  // Aumenta a cada pedido; pedidos antigos que terminam depois são ignorados
  int _pedido = 0;
  // Erros seguidos sem tocar nada; evita pular para sempre com repetir ligado
  int _falhasSeguidas = 0;
  // Uma falha pode chegar duas vezes (exceção + errorStream): trata só uma
  String? _ultimaFalha;
  // Evita restaurar mais de uma vez na mesma sessão
  bool _restaurado = false;
  // Salva a posição de tempo em tempo para não perder muito se o app for
  // encerrado sem passar por pausa (troca de música, botão home, etc.)
  Timer? _temporizadorSalvar;

  // Criado no primeiro uso (na prática, ao abrir a tela de reprodução)
  AudioPlayer get _player {
    final existente = _playerCriado;
    if (existente != null) return existente;
    final novo = _playerInjetado ?? _criarPlayer?.call() ?? AudioPlayer();
    _playerCriado = novo;
    _ouvir(novo);
    _temporizadorSalvar = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _salvarEstado(),
    );
    return novo;
  }

  MusicaModel? get atual =>
      _indice != null && _indice! < _fila.length ? _fila[_indice!] : null;
  // O que ainda vai tocar depois da atual
  List<MusicaModel> get proximas {
    final indice = _indice;
    return indice == null ? const [] : _fila.sublist(indice + 1);
  }

  // Considera o repetir fila, que volta para a primeira
  MusicaModel? get aSeguir {
    final seguintes = proximas;
    if (seguintes.isNotEmpty) return seguintes.first;
    return repetir == ModoRepetir.desligado || _fila.isEmpty
        ? null
        : _fila.first;
  }

  bool get tocando => _tocando;
  Stream<Duration> get posicao => _player.positionStream;
  Duration get posicaoAgora => _playerCriado?.position ?? Duration.zero;
  Duration get duracaoAtual =>
      _player.duration ?? Duration(milliseconds: atual?.duracao ?? 0);
  Stream<String> get erros => _erros.stream;
  bool get aleatorio => _configuracoes.aleatorio;
  ModoRepetir get repetir => _configuracoes.repetir;

  // autoPlay=false e posicaoInicial são usados ao restaurar a última fila
  // depois que o app foi reaberto: carrega a música mas não toca sozinho
  Future<void> tocarFila(
    List<MusicaModel> fila,
    int indice, {
    bool autoPlay = true,
    Duration? posicaoInicial,
  }) async {
    final pedido = ++_pedido;
    _falhasSeguidas = 0;
    _ultimaFalha = null;
    _ordemOriginal = List.of(fila);
    // A fila restaurada (autoPlay: false) já foi salva na ordem embaralhada
    if (aleatorio && autoPlay) {
      final escolhida = fila[indice];
      _fila = [
        escolhida,
        ...List.of(fila)
          ..removeAt(indice)
          ..shuffle(_sorteio),
      ];
      indice = 0;
    } else {
      _fila = List.of(fila);
    }
    _indice = indice;
    notifyListeners();
    try {
      await _player.setAudioSources(
        _fila.map(_fonte).toList(),
        initialIndex: indice,
        initialPosition: posicaoInicial,
      );
      if (pedido != _pedido) return;
      await _player.setLoopMode(_loopMode(repetir));
      if (pedido != _pedido) return;
      if (autoPlay) unawaited(_player.play());
      // EQ depois do play: se o aparelho não tiver EQ, a música toca mesmo assim
      final preparar = aoPrepararAudio;
      if (preparar != null) {
        unawaited(
          preparar()
              .timeout(const Duration(seconds: 3))
              .catchError((Object _) {}),
        );
      }
      await _salvarEstado();
    } catch (_) {
      if (pedido == _pedido) await _falhou(indice);
    }
  }

  // =========================
  // FILA
  // =========================
  Future<void> tocarTudo(List<MusicaModel> musicas) async {
    if (musicas.isEmpty) return;
    if (aleatorio) await _configuracoes.definirAleatorio(false);
    await tocarFila(musicas, 0);
  }

  Future<void> tocarEmbaralhado(List<MusicaModel> musicas) async {
    if (musicas.isEmpty) return;
    if (!aleatorio) await _configuracoes.definirAleatorio(true);
    await tocarFila(musicas, _sorteio.nextInt(musicas.length));
  }

  // Toque em uma faixa solta: pula até ela se já está na fila, senão encaixa
  // depois da atual. Sem fila nenhuma, a lista da tela vira a fila.
  Future<void> tocarDaLista(List<MusicaModel> lista, int indice) async {
    if (atual == null) return tocarFila(lista, indice);
    final musica = lista[indice];
    final posicao = _fila.indexWhere((m) => m.id == musica.id);
    if (posicao >= 0) return _tocarIndice(posicao);
    await tocarEmSeguida(musica);
    await _tocarIndice(_indice! + 1);
  }

  // i conta a partir da primeira de proximas
  Future<void> tocarProxima(int i) => _tocarIndice(_indice! + 1 + i);

  Future<void> _tocarIndice(int indice) async {
    _indice = indice;
    notifyListeners();
    await _player.seek(Duration.zero, index: indice);
    unawaited(_player.play());
    unawaited(_salvarEstado());
  }

  Future<void> tocarEmSeguida(MusicaModel musica) async {
    final indice = _indice;
    if (atual == null || indice == null) return tocarFila([musica], 0);
    if (atual!.id == musica.id) return;
    final jaNaFila = proximas.indexWhere((m) => m.id == musica.id);
    if (jaNaFila >= 0) return moverProxima(jaNaFila, 0);
    await _inserir(indice + 1, musica);
  }

  Future<void> adicionarAFila(MusicaModel musica) async {
    if (atual == null) return tocarFila([musica], 0);
    await _inserir(_fila.length, musica);
  }

  Future<void> _inserir(int indice, MusicaModel musica) async {
    _fila.insert(indice, musica);
    _ordemOriginal.add(musica);
    notifyListeners();
    await _player.insertAudioSource(indice, _fonte(musica));
    unawaited(_salvarEstado());
  }

  Future<void> moverProxima(int de, int para) async {
    if (de == para) return;
    final base = _indice! + 1;
    _fila.insert(base + para, _fila.removeAt(base + de));
    notifyListeners();
    await _player.moveAudioSource(base + de, base + para);
    unawaited(_salvarEstado());
  }

  Future<void> removerProxima(int i) async {
    final indice = _indice! + 1 + i;
    final removida = _fila.removeAt(indice);
    _ordemOriginal.remove(removida);
    notifyListeners();
    await _player.removeAudioSourceAt(indice);
    unawaited(_salvarEstado());
  }

  // Deixa só a música atual, sem interromper ela
  Future<void> limparFila() async {
    final indice = _indice;
    final musica = atual;
    if (musica == null || indice == null) return;
    final total = _fila.length;
    _fila = [musica];
    _ordemOriginal = [musica];
    _indice = 0;
    notifyListeners();
    if (indice + 1 < total) {
      await _player.removeAudioSourceRange(indice + 1, total);
    }
    if (indice > 0) await _player.removeAudioSourceRange(0, indice);
    unawaited(_salvarEstado());
  }

  // Troca tudo que vem depois da atual, sem interromper ela
  Future<void> _trocarProximas(List<MusicaModel> novas) async {
    final indice = _indice;
    if (atual == null || indice == null) return;
    final total = _fila.length;
    _fila = [..._fila.take(indice + 1), ...novas];
    notifyListeners();
    if (indice + 1 < total) {
      await _player.removeAudioSourceRange(indice + 1, total);
    }
    if (novas.isNotEmpty) {
      await _player.addAudioSources(novas.map(_fonte).toList());
    }
    unawaited(_salvarEstado());
  }

  List<MusicaModel> _naOrdemOriginal(List<MusicaModel> musicas) {
    final posicao = {for (final (i, m) in _ordemOriginal.indexed) m.id: i};
    return List.of(musicas)
      ..sort((a, b) => (posicao[a.id] ?? 0).compareTo(posicao[b.id] ?? 0));
  }

  Future<void> alternarPlayPause() async {
    if (atual == null) return;
    // Fila acabou: recomeça da primeira
    if (_player.processingState == ProcessingState.completed) {
      await _player.seek(Duration.zero, index: 0);
      unawaited(_player.play());
      return;
    }
    if (_player.playing) {
      await _player.pause();
      unawaited(_salvarEstado());
    } else {
      unawaited(_player.play());
    }
  }

  // Chamado pelo nativo (TaskRemovedService.kt) quando o app é removido dos
  // recentes: diferente de alternarPlayPause, nunca recomeça a fila
  Future<void> pausarAoFecharApp() async {
    if (_playerCriado == null || !_player.playing) return;
    await _player.pause();
    unawaited(_salvarEstado());
  }

  // Lê a última fila salva e carrega ela pausada, na posição em que estava
  // (sem tocar sozinho: o app foi encerrado de propósito ao ser fechado)
  Future<void> restaurarUltimaFila(List<MusicaModel> todasMusicas) async {
    if (_restaurado || atual != null) return;
    _restaurado = true;
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList(_chaveFilaIds);
    final indice = prefs.getInt(_chaveFilaIndice);
    if (ids == null || ids.isEmpty || indice == null) return;
    final porId = {for (final m in todasMusicas) m.id: m};
    // Arquivo apagado desde então sai da fila e muda a posição dos seguintes,
    // então o índice salvo é contado só entre os que sobraram
    final fila = <MusicaModel>[];
    var indiceNovo = 0;
    var atualExiste = false;
    for (final (i, id) in ids.indexed) {
      final musica = porId[int.tryParse(id)];
      if (musica == null) continue;
      if (i < indice) indiceNovo++;
      if (i == indice) atualExiste = true;
      fila.add(musica);
    }
    // A que estava tocando sumiu: não troca por outra sem o usuário pedir
    if (!atualExiste) return;
    final posicaoMs = prefs.getInt(_chaveFilaPosicaoMs) ?? 0;
    await tocarFila(
      fila,
      indiceNovo,
      autoPlay: false,
      posicaoInicial: Duration(milliseconds: posicaoMs),
    );
  }

  Future<void> _salvarEstado() async {
    final prefs = await SharedPreferences.getInstance();
    if (_fila.isEmpty || _indice == null) {
      await prefs.remove(_chaveFilaIds);
      await prefs.remove(_chaveFilaIndice);
      await prefs.remove(_chaveFilaPosicaoMs);
      return;
    }
    await prefs.setStringList(_chaveFilaIds, [
      for (final m in _fila) '${m.id}',
    ]);
    await prefs.setInt(_chaveFilaIndice, _indice!);
    await prefs.setInt(_chaveFilaPosicaoMs, _player.position.inMilliseconds);
  }

  Future<void> proxima() async {
    if (_player.hasNext) {
      await _player.seekToNext();
    } else if (atual != null) {
      // Última da fila: para e volta ao começo dela
      await _player.pause();
      await _player.seek(Duration.zero);
    }
  }

  Future<void> anterior() async {
    // Mais de 3 segundos tocados: volta ao começo da mesma música
    if (_player.position > const Duration(seconds: 3)) {
      await _player.seek(Duration.zero);
    } else if (_player.hasPrevious) {
      await _player.seekToPrevious();
    } else {
      await _player.seek(Duration.zero);
    }
  }

  Future<void> irPara(Duration posicao) => _player.seek(posicao);

  // Desligado, depois repetir fila, depois repetir música
  Future<void> alternarRepetir() async {
    final proximo =
        ModoRepetir.values[(repetir.index + 1) % ModoRepetir.values.length];
    await _configuracoes.definirRepetir(proximo);
    await _player.setLoopMode(_loopMode(proximo));
    notifyListeners();
  }

  Future<void> alternarAleatorio() async {
    final ligar = !aleatorio;
    await _configuracoes.definirAleatorio(ligar);
    // Só mexe no que ainda vai tocar; a atual continua sem cortar
    await _trocarProximas(
      ligar
          ? (List.of(proximas)..shuffle(_sorteio))
          : _naOrdemOriginal(proximas),
    );
    notifyListeners();
  }

  LoopMode _loopMode(ModoRepetir modo) => switch (modo) {
    ModoRepetir.desligado => LoopMode.off,
    ModoRepetir.fila => LoopMode.all,
    // Não usa LoopMode.one: nele o "próxima" (app e notificação) repete a
    // mesma música. A repetição é feita em _ouvir, quando a música acaba.
    ModoRepetir.musica => LoopMode.all,
  };

  AudioSource _fonte(MusicaModel m) =>
      AudioSource.file(m.caminho, tag: _mediaItem(m));

  // Dados mostrados na notificação e na tela bloqueada
  MediaItem _mediaItem(MusicaModel m) => MediaItem(
    id: '${m.id}',
    title: m.titulo,
    artist: m.artista,
    album: m.album,
    duration: Duration(milliseconds: m.duracao),
    artUri: m.albumId == null
        ? null
        : Uri.parse('content://media/external/audio/albumart/${m.albumId}'),
  );

  void _ouvir(AudioPlayer player) {
    _inscricoes.add(
      player.currentIndexStream.listen((indice) {
        if (indice == null || indice == _indice) return;
        _indice = indice;
        notifyListeners();
        unawaited(_salvarEstado());
      }),
    );
    _inscricoes.add(
      player.playerStateStream.listen((estado) {
        if (estado.playing && estado.processingState == ProcessingState.ready) {
          _falhasSeguidas = 0;
          _ultimaFalha = null;
        }
        // No fim da fila o just_audio continua com playing = true
        final tocando =
            estado.playing &&
            estado.processingState != ProcessingState.completed;
        if (tocando == _tocando) return;
        _tocando = tocando;
        notifyListeners();
      }),
    );
    // Repetir uma: música que acabou sozinha volta ao começo dela mesma
    _inscricoes.add(
      player.positionDiscontinuityStream.listen((salto) {
        if (repetir != ModoRepetir.musica) return;
        if (salto.reason != PositionDiscontinuityReason.autoAdvance) return;
        final anterior = salto.previousEvent.currentIndex;
        if (anterior != null) _player.seek(Duration.zero, index: anterior);
      }),
    );
    // No just_audio 0.10 os erros de faixa chegam só pelo errorStream
    _inscricoes.add(player.errorStream.listen((erro) => _falhou(erro.index)));
  }

  // Arquivo sumiu ou não abre: avisa e pula para a próxima, se houver
  Future<void> _falhou(int? indice) async {
    final chave = '$_pedido:${indice ?? _indice}';
    if (chave == _ultimaFalha) return;
    _ultimaFalha = chave;
    _erros.add(mensagemErro);
    final player = _playerCriado;
    if (player == null) return;
    _falhasSeguidas++;
    if (_falhasSeguidas >= _fila.length) return;
    if (player.hasNext) {
      await player.seekToNext();
      unawaited(player.play());
    }
  }

  @override
  void dispose() {
    _temporizadorSalvar?.cancel();
    for (final i in _inscricoes) {
      i.cancel();
    }
    _erros.close();
    _playerCriado?.dispose();
    super.dispose();
  }
}
