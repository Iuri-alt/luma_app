import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luma_app/services/armazenamento_service.dart';
import 'package:luma_app/services/musica_service.dart';
import 'package:permission_handler/permission_handler.dart';

class _ArmazenamentoFalso extends ArmazenamentoService {
  int pedidos = 0;
  final resposta = Completer<bool>();
  final ordem = <String>[];

  @override
  Future<void> solicitarNotificacoes() async => ordem.add('notificacoes');

  @override
  Future<bool> verificarPermissao() async => false;

  @override
  Future<bool> solicitarPermissao() {
    pedidos++;
    ordem.add('musica');
    return resposta.future;
  }
}

class _ArmazenamentoComMusicas extends ArmazenamentoService {
  @override
  Future<void> solicitarNotificacoes() async {}

  @override
  Future<bool> verificarPermissao() async => true;
}

// Respostas do DispositivoCanal.kt
const _respostas = {
  'musicas': [
    {
      'id': 1,
      'titulo': 'Faixa',
      'artista': '<unknown>',
      'album': null,
      'caminho': '/m/1.mp3',
      'duracao': 1000,
      'tamanho': 10,
      'albumId': 7,
      'adicionadaEm': null,
      'ehMusica': true,
    },
    {
      'id': 2,
      'titulo': 'Toque',
      'artista': 'X',
      'album': 'Y',
      'caminho': '/m/2.ogg',
      'duracao': 500,
      'tamanho': 5,
      'albumId': 8,
      'adicionadaEm': 100,
      'ehMusica': false,
    },
    {'id': 3, 'titulo': 'Sem arquivo', 'caminho': null, 'ehMusica': true},
  ],
  'albuns': [
    {'id': 7, 'nome': '<unknown>', 'artista': null, 'quantidade': 4},
    {'id': 8, 'nome': 'Toques', 'artista': 'X', 'quantidade': 1},
  ],
};

void main() {
  final mensageiro =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const canal = MethodChannel('com.luma.player/dispositivo');
  Map<String, Object?> respostas = {};

  setUp(() {
    respostas = {..._respostas};
    mensageiro.setMockMethodCallHandler(canal, (chamada) async {
      final resposta = respostas[chamada.method];
      if (resposta is Exception) throw resposta;
      return resposta;
    });
  });

  test('permissão pedida depende da versão do Android', () async {
    const permissoes = MethodChannel(
      'flutter.baseflow.com/permissions/methods',
    );
    final pedidas = <Object?>[];
    mensageiro.setMockMethodCallHandler(permissoes, (chamada) async {
      final codigos = chamada.arguments as List;
      pedidas.addAll(codigos);
      return {for (final c in codigos) c: 1};
    });
    for (final versao in [32, 33]) {
      respostas['versaoAndroid'] = versao;
      expect(await ArmazenamentoService().solicitarPermissao(), isTrue);
    }
    expect(pedidas, [Permission.storage.value, Permission.audio.value]);
  });

  test('falha na leitura sobe como erro, não como biblioteca vazia', () async {
    respostas['musicas'] = PlatformException(code: 'falha');
    final service = MusicaService(armazenamento: _ArmazenamentoComMusicas());
    await expectLater(service.buscarMusicas(), throwsA(isA<Exception>()));
    expect(await service.escanear(), isFalse);
  });

  test('dois pedidos de permissão ao mesmo tempo viram um só', () async {
    final armazenamento = _ArmazenamentoFalso();
    final service = MusicaService(armazenamento: armazenamento);
    final a = service.garantirPermissao();
    final b = service.garantirPermissao();
    await Future<void>.delayed(Duration.zero);
    armazenamento.resposta.complete(true);
    expect(await a, isTrue);
    expect(await b, isTrue);
    expect(armazenamento.pedidos, 1);
  });

  test(
    'buscarMusicas tira toques e troca <unknown> por Desconhecido',
    () async {
      final service = MusicaService(armazenamento: _ArmazenamentoComMusicas());
      final musicas = await service.buscarMusicas();
      expect(musicas.map((m) => m.id), [1]);
      expect(musicas.single.artista, 'Artista Desconhecido');
      expect(musicas.single.album, 'Álbum Desconhecido');
      expect(musicas.single.albumId, 7);
    },
  );

  test('buscarAlbuns conta só músicas e some com álbum só de toques', () async {
    final service = MusicaService(armazenamento: _ArmazenamentoComMusicas());
    final albuns = await service.buscarAlbuns();
    expect(albuns.single.id, 7);
    expect(albuns.single.nome, 'Álbum Desconhecido');
    expect(albuns.single.artista, 'Artista Desconhecido');
    expect(albuns.single.quantidadeMusicas, 1);
  });

  test('pede notificações depois da música, uma vez só', () async {
    final armazenamento = _ArmazenamentoFalso();
    final service = MusicaService(armazenamento: armazenamento);
    final a = service.garantirPermissao();
    final b = service.garantirPermissao();
    await Future<void>.delayed(Duration.zero);
    expect(armazenamento.ordem, ['musica']);
    armazenamento.resposta.complete(true);
    await Future.wait([a, b]);
    expect(armazenamento.ordem, ['musica', 'notificacoes']);
  });
}
