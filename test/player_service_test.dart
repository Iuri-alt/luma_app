import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:luma_app/models/musica_model.dart';
import 'package:luma_app/services/configuracoes_service.dart';
import 'package:luma_app/services/player_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

PlaybackEvent _evento(int indice) => PlaybackEvent(currentIndex: indice);

void main() {
  late ConfiguracoesService config;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    config = ConfiguracoesService();
    await config.carregar();
  });

  test('erro no meio da fila avisa e pula para a próxima', () async {
    final falso = AudioPlayerFalso();
    final service = PlayerService(player: falso, configuracoes: config);
    final mensagens = <String>[];
    service.erros.listen(mensagens.add);

    await service.tocarFila([musicaFalsa(1, 'A'), musicaFalsa(2, 'B')], 0);
    falso.erros.add(PlayerException(1, 'arquivo sumiu', 1));
    await Future<void>.delayed(Duration.zero);

    expect(mensagens, [PlayerService.mensagemErro]);
    expect(falso.pulos, 1);
  });

  test('toques rápidos: só a última música escolhida toca', () async {
    final falso = AudioPlayerFalso()..segurarCarga = true;
    final service = PlayerService(player: falso, configuracoes: config);
    final primeira = service.tocarFila([musicaFalsa(1, 'A')], 0);
    final segunda = service.tocarFila([musicaFalsa(2, 'B')], 0);
    await Future<void>.delayed(Duration.zero);
    falso.carregando[1].complete();
    await segunda;
    falso.carregando[0].complete();
    await primeira;
    expect(falso.plays, 1);
    expect(service.atual!.id, 2);
  });

  test('repetir alterna desligado, fila, música e aplica no player', () async {
    final falso = AudioPlayerFalso();
    final service = PlayerService(player: falso, configuracoes: config);
    await service.alternarRepetir();
    expect(service.repetir, ModoRepetir.fila);
    await service.alternarRepetir();
    expect(service.repetir, ModoRepetir.musica);
    await service.alternarRepetir();
    expect(service.repetir, ModoRepetir.desligado);
    // "música" usa LoopMode.all no player; a repetição é feita pelo app
    expect(falso.loops, [LoopMode.all, LoopMode.all, LoopMode.off]);
    expect(config.repetir, ModoRepetir.desligado);
  });

  List<MusicaModel> musicas(int n) => [
    for (var i = 1; i <= n; i++) musicaFalsa(i, 'M$i'),
  ];
  List<int> ids(Iterable<MusicaModel> lista) => [for (final m in lista) m.id];
  // O player precisa estar sempre com a mesma fila que a tela mostra
  void conferirPlayer(PlayerService service, AudioPlayerFalso falso) {
    expect(falso.caminhos, [
      for (final m in [service.atual!, ...service.proximas]) m.caminho,
    ]);
  }

  test('aleatório embaralha só as próximas e desligar desfaz', () async {
    final falso = AudioPlayerFalso();
    final service = PlayerService(player: falso, configuracoes: config);
    await service.tocarFila(musicas(30), 0);

    await service.alternarAleatorio();
    expect(config.aleatorio, isTrue);
    expect(service.atual!.id, 1);
    final embaralhadas = ids(service.proximas);
    expect(embaralhadas, isNot([for (var i = 2; i <= 30; i++) i]));
    expect(embaralhadas.toSet(), {for (var i = 2; i <= 30; i++) i});
    conferirPlayer(service, falso);

    await service.alternarAleatorio();
    expect(ids(service.proximas), [for (var i = 2; i <= 30; i++) i]);
    conferirPlayer(service, falso);
  });

  test('tocarFila aplica modos salvos', () async {
    await config.definirAleatorio(true);
    await config.definirRepetir(ModoRepetir.musica);
    final falso = AudioPlayerFalso();
    final service = PlayerService(player: falso, configuracoes: config);
    await service.tocarFila(musicas(30), 9);
    expect(falso.loops.last, LoopMode.all);
    // A escolhida vem primeiro e o resto embaralhado
    expect(service.atual!.id, 10);
    expect(service.proximas.length, 29);
    expect(falso.indiceInicialUsado, 0);
    conferirPlayer(service, falso);
  });

  test('tocarTudo desliga o aleatório e tocarEmbaralhado liga', () async {
    final falso = AudioPlayerFalso();
    final service = PlayerService(player: falso, configuracoes: config);
    await service.tocarEmbaralhado(musicas(5));
    expect(config.aleatorio, isTrue);
    expect(service.proximas.length, 4);
    await service.tocarTudo(musicas(5));
    expect(config.aleatorio, isFalse);
    expect(service.atual!.id, 1);
    expect(ids(service.proximas), [2, 3, 4, 5]);
  });

  test('mover e remover na fila muda a tela e o player', () async {
    final falso = AudioPlayerFalso();
    final service = PlayerService(player: falso, configuracoes: config);
    await service.tocarFila(musicas(5), 0);
    await service.moverProxima(0, 2);
    expect(ids(service.proximas), [3, 4, 2, 5]);
    conferirPlayer(service, falso);
    await service.removerProxima(1);
    expect(ids(service.proximas), [3, 2, 5]);
    conferirPlayer(service, falso);
  });

  test('limpar deixa só a música atual', () async {
    final falso = AudioPlayerFalso();
    final service = PlayerService(player: falso, configuracoes: config);
    await service.tocarFila(musicas(5), 2);
    await service.limparFila();
    expect(service.atual!.id, 3);
    expect(service.proximas, isEmpty);
    conferirPlayer(service, falso);
  });

  test('tocarDaLista pula na fila ou encaixa depois da atual', () async {
    final falso = AudioPlayerFalso();
    final service = PlayerService(player: falso, configuracoes: config);
    final todas = musicas(6);
    // Sem fila: a lista vira a fila
    await service.tocarDaLista(todas.sublist(0, 3), 0);
    expect(ids(service.proximas), [2, 3]);
    // Já está na fila: pula até ela
    await service.tocarDaLista(todas, 1);
    expect(service.atual!.id, 2);
    expect(falso.buscas.last, (Duration.zero, 1));
    // Não está: entra depois da atual e toca
    await service.tocarDaLista(todas, 5);
    expect(service.atual!.id, 6);
    expect(ids(service.proximas), [3]);
    expect(falso.caminhos, ['/1.mp3', '/2.mp3', '/6.mp3', '/3.mp3']);
  });

  test('tocar em seguida move quem já está na fila', () async {
    final falso = AudioPlayerFalso();
    final service = PlayerService(player: falso, configuracoes: config);
    final todas = musicas(4);
    await service.tocarFila(todas, 0);
    await service.tocarEmSeguida(todas[3]);
    expect(ids(service.proximas), [4, 2, 3]);
    await service.adicionarAFila(musicaFalsa(9, 'M9'));
    expect(ids(service.proximas), [4, 2, 3, 9]);
    conferirPlayer(service, falso);
  });

  test('aSeguir volta para a primeira com repetir fila', () async {
    final service = PlayerService(
      player: AudioPlayerFalso(),
      configuracoes: config,
    );
    await service.tocarFila(musicas(3), 2);
    expect(service.aSeguir, isNull);
    await service.alternarRepetir();
    expect(service.aSeguir!.id, 1);
  });

  test('próxima na última para e volta ao começo dela', () async {
    final falso = AudioPlayerFalso()..proximaExiste = false;
    final service = PlayerService(player: falso, configuracoes: config);
    await service.tocarFila(musicas(1), 0);
    await service.proxima();
    expect(falso.pulos, 0);
    expect(falso.pausas, 1);
    expect(falso.buscas.last, (Duration.zero, null));
  });

  test('fila restaurada não é embaralhada de novo', () async {
    await config.definirAleatorio(true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('luma_fila_ids', ['3', '1', '2']);
    await prefs.setInt('luma_fila_indice', 0);
    final service = PlayerService(
      player: AudioPlayerFalso(),
      configuracoes: config,
    );
    await service.restaurarUltimaFila(musicas(3));
    expect(service.atual!.id, 3);
    expect(ids(service.proximas), [1, 2]);
  });

  test('EQ que falha ou trava não impede a música de tocar', () async {
    final falso = AudioPlayerFalso();
    final service = PlayerService(
      player: falso,
      configuracoes: config,
      aoPrepararAudio: () => Completer<void>().future,
    );
    await service.tocarFila([musicaFalsa(1, 'A')], 0);
    expect(falso.plays, 1);

    final falso2 = AudioPlayerFalso();
    final service2 = PlayerService(
      player: falso2,
      configuracoes: config,
      aoPrepararAudio: () async => throw Exception('sem EQ'),
    );
    final mensagens = <String>[];
    service2.erros.listen(mensagens.add);
    await service2.tocarFila([musicaFalsa(1, 'A')], 0);
    await Future<void>.delayed(Duration.zero);
    expect(falso2.plays, 1);
    expect(mensagens, isEmpty);
  });

  test('fila toda com erro e repetir ligado não pula para sempre', () async {
    final falso = AudioPlayerFalso();
    final service = PlayerService(player: falso, configuracoes: config);
    await service.tocarFila([musicaFalsa(1, 'A'), musicaFalsa(2, 'B')], 0);
    for (var i = 0; i < 6; i++) {
      falso.erros.add(PlayerException(1, 'erro $i', i % 2));
      await Future<void>.delayed(Duration.zero);
    }
    // A 1ª falha pula para a 2ª; a 2ª falha e para (todas já tentadas)
    expect(falso.pulos, 1);
  });

  test('falha ao carregar avisa e pula uma vez só', () async {
    final falso = AudioPlayerFalso()..falharCarga = true;
    final service = PlayerService(player: falso, configuracoes: config);
    final mensagens = <String>[];
    service.erros.listen(mensagens.add);
    await service.tocarFila([musicaFalsa(1, 'A'), musicaFalsa(2, 'B')], 0);
    await Future<void>.delayed(Duration.zero);
    expect(mensagens.length, 1);
    expect(falso.pulos, 1);
  });

  test(
    'mesma música falhando de novo depois de tocar outra avisa de novo',
    () async {
      final falso = AudioPlayerFalso();
      final service = PlayerService(player: falso, configuracoes: config);
      final mensagens = <String>[];
      service.erros.listen(mensagens.add);
      await service.tocarFila([musicaFalsa(1, 'A'), musicaFalsa(2, 'B')], 0);
      falso.erros.add(PlayerException(1, 'A quebrada', 0));
      await Future<void>.delayed(Duration.zero);
      falso.estados.add(PlayerState(true, ProcessingState.ready));
      await Future<void>.delayed(Duration.zero);
      falso.erros.add(PlayerException(1, 'A quebrada de novo', 0));
      await Future<void>.delayed(Duration.zero);
      expect(mensagens.length, 2);
    },
  );

  test('fim da fila mostra play e tocar de novo recomeça do início', () async {
    final falso = AudioPlayerFalso();
    final service = PlayerService(player: falso, configuracoes: config);
    await service.tocarFila([
      musicaFalsa(1, 'A'),
      musicaFalsa(2, 'B'),
      musicaFalsa(3, 'C'),
    ], 2);
    falso.estados.add(PlayerState(true, ProcessingState.ready));
    await Future<void>.delayed(Duration.zero);
    expect(service.tocando, isTrue);
    falso
      ..tocandoAgora = true
      ..estadoAgora = ProcessingState.completed;
    falso.estados.add(PlayerState(true, ProcessingState.completed));
    await Future<void>.delayed(Duration.zero);
    expect(service.tocando, isFalse);
    final playsAntes = falso.plays;
    await service.alternarPlayPause();
    expect(falso.buscas.last, (Duration.zero, 0));
    expect(falso.plays, playsAntes + 1);
  });

  test('com repetir uma, música que termina sozinha volta ao começo', () async {
    final falso = AudioPlayerFalso();
    final service = PlayerService(player: falso, configuracoes: config);
    await service.tocarFila([musicaFalsa(1, 'A'), musicaFalsa(2, 'B')], 0);
    await service.alternarRepetir();
    await service.alternarRepetir();
    expect(service.repetir, ModoRepetir.musica);
    falso.saltos.add(
      PositionDiscontinuity(
        PositionDiscontinuityReason.autoAdvance,
        _evento(0),
        _evento(1),
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(falso.buscas.last, (Duration.zero, 0));
  });

  test(
    'com repetir uma, próxima (app ou notificação) troca de música',
    () async {
      final falso = AudioPlayerFalso();
      final service = PlayerService(player: falso, configuracoes: config);
      await service.tocarFila([musicaFalsa(1, 'A'), musicaFalsa(2, 'B')], 0);
      await config.definirRepetir(ModoRepetir.musica);
      await service.proxima();
      expect(falso.pulos, 1);
      falso.saltos.add(
        PositionDiscontinuity(
          PositionDiscontinuityReason.seek,
          _evento(0),
          _evento(1),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(falso.buscas, isEmpty);
    },
  );

  test('tocarFila com autoPlay: false carrega mas não toca', () async {
    final falso = AudioPlayerFalso();
    final service = PlayerService(player: falso, configuracoes: config);
    await service.tocarFila(
      [musicaFalsa(1, 'A')],
      0,
      autoPlay: false,
      posicaoInicial: const Duration(seconds: 30),
    );
    expect(falso.plays, 0);
    expect(service.atual!.id, 1);
    expect(falso.posicaoInicialUsada, const Duration(seconds: 30));
  });

  test('restaurarUltimaFila carrega a fila salva pausada', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('luma_fila_ids', ['1', '2']);
    await prefs.setInt('luma_fila_indice', 1);
    await prefs.setInt('luma_fila_posicao_ms', 15000);
    final falso = AudioPlayerFalso();
    final service = PlayerService(player: falso, configuracoes: config);

    await service.restaurarUltimaFila([musicaFalsa(1, 'A'), musicaFalsa(2, 'B')]);

    expect(service.atual!.id, 2);
    expect(falso.plays, 0);
    expect(falso.indiceInicialUsado, 1);
    expect(falso.posicaoInicialUsada, const Duration(milliseconds: 15000));
  });

  test('arquivo apagado não troca a música restaurada', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('luma_fila_ids', ['1', '2', '3']);
    await prefs.setInt('luma_fila_indice', 1);
    final falso = AudioPlayerFalso();
    final service = PlayerService(player: falso, configuracoes: config);
    await service.restaurarUltimaFila([musicaFalsa(2, 'B'), musicaFalsa(3, 'C')]);
    expect(service.atual!.id, 2);
    expect(falso.indiceInicialUsado, 0);

    await prefs.setStringList('luma_fila_ids', ['1', '2', '3']);
    await prefs.setInt('luma_fila_indice', 1);
    final semAtual = PlayerService(
      player: AudioPlayerFalso(),
      configuracoes: config,
    );
    await semAtual.restaurarUltimaFila([
      musicaFalsa(1, 'A'),
      musicaFalsa(3, 'C'),
    ]);
    expect(semAtual.atual, isNull);
  });

  test('restaurarUltimaFila não faz nada sem estado salvo', () async {
    final falso = AudioPlayerFalso();
    final service = PlayerService(player: falso, configuracoes: config);
    await service.restaurarUltimaFila([musicaFalsa(1, 'A')]);
    expect(service.atual, isNull);
  });

  test('tocarFila salva a fila para restaurar depois', () async {
    final falso = AudioPlayerFalso();
    final service = PlayerService(player: falso, configuracoes: config);
    await service.tocarFila([musicaFalsa(1, 'A'), musicaFalsa(2, 'B')], 1);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('luma_fila_ids'), ['1', '2']);
    expect(prefs.getInt('luma_fila_indice'), 1);
  });

  test('pausarAoFecharApp pausa quando está tocando', () async {
    final falso = AudioPlayerFalso();
    final service = PlayerService(player: falso, configuracoes: config);
    await service.tocarFila([musicaFalsa(1, 'A')], 0);
    falso.tocandoAgora = true;

    await service.pausarAoFecharApp();

    expect(falso.pausas, 1);
    expect(falso.tocandoAgora, isFalse);
  });

  test('pausarAoFecharApp não faz nada sem música tocando', () async {
    final falso = AudioPlayerFalso();
    final service = PlayerService(player: falso, configuracoes: config);
    await service.pausarAoFecharApp();
    expect(falso.pausas, 0);
  });
}
