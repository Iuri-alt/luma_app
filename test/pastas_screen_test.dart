import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luma_app/models/musica_model.dart';
import 'package:luma_app/pastas_screen.dart';
import 'package:luma_app/services/armazenamento_service.dart';
import 'package:luma_app/services/configuracoes_service.dart';
import 'package:luma_app/services/dispositivo_service.dart';
import 'package:luma_app/services/musica_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

const _raiz = '/storage/emulated/0';

MusicaModel _musica(int id, String caminho) => musicaFalsa(
  id,
  caminho,
  caminho: '$_raiz/$caminho',
  duracao: 200000,
  tamanho: 1024,
);

class _Armazenamento extends ArmazenamentoService {
  bool permitido = true;

  @override
  Future<bool> verificarPermissao() async => permitido;
  @override
  Future<bool> solicitarPermissao() async => permitido;
  @override
  Future<void> solicitarNotificacoes() async {}
}

void main() {
  late ConfiguracoesService config;
  late MusicaService musicas;
  late _Armazenamento armazenamento;
  late DispositivoServiceFalso dispositivo;

  Future<void> abrir(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    config = ConfiguracoesService();
    await config.carregar();
    armazenamento = _Armazenamento();
    dispositivo = DispositivoServiceFalso(
      lidas: [
        _musica(0, 'Music/FLAC/a.flac'),
        _musica(1, 'Music/MP3/b.mp3'),
        _musica(2, 'Download/c.mp3'),
      ],
      usos: const [
        UsoArmazenamento(
          raiz: _raiz,
          total: 4 * 1024 * 1024 * 1024,
          livre: 1024 * 1024 * 1024,
          removivel: false,
        ),
      ],
    );
    musicas = MusicaService(
      armazenamento: armazenamento,
      configuracoes: config,
      dispositivo: dispositivo,
    );
    await musicas.buscarMusicas();
    await tester.pumpWidget(
      MaterialApp(
        home: PastasScreen(
          musicaService: musicas,
          configuracoesService: config,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('mostra espaço, pastas e abre subpasta', (tester) async {
    await abrir(tester);
    expect(find.text('3,0 GB usados', findRichText: true), findsOneWidget);
    expect(find.text('1,0 GB livres'), findsOneWidget);
    expect(find.text('2 subpastas · 2 arquivos'), findsOneWidget);
    await tester.tap(find.text('Music'));
    await tester.pumpAndSettle();
    expect(find.text('Interno  /  Music'), findsOneWidget);
    expect(find.text('1 arquivo · 1,0 KB'), findsNWidgets(2));
    await tester.tap(find.byTooltip('Subir uma pasta'));
    await tester.pumpAndSettle();
    expect(find.text('Download'), findsOneWidget);
  });

  testWidgets('desmarcar pasta tira as músicas da biblioteca', (tester) async {
    await abrir(tester);
    await tester.tap(find.bySemanticsLabel('Usar Music'));
    await tester.pumpAndSettle();
    expect(musicas.musicas.length, 1);
    expect(
      find.text('1 pasta · 1 arquivo de áudio', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('formato e áudios curtos filtram na hora', (tester) async {
    await abrir(tester);
    await tester.tap(find.text('MP3'));
    await tester.pumpAndSettle();
    expect(musicas.musicas.single.caminho, endsWith('a.flac'));
    await tester.tap(find.text('Ignorar áudios curtos'));
    await tester.pumpAndSettle();
    expect(config.filtros.ignorarCurtos, isFalse);
  });

  testWidgets('escanear procura nas pastas e relê a biblioteca', (
    tester,
  ) async {
    await abrir(tester);
    expect(find.text('Nunca escaneado'), findsOneWidget);
    dispositivo.lidas = [...dispositivo.lidas, _musica(3, 'Music/novo.mp3')];
    await tester.tap(find.text('Escanear biblioteca'));
    await tester.pumpAndSettle();
    expect(dispositivo.escaneadas, ['$_raiz/Music', '$_raiz/Download']);
    expect(musicas.musicas.length, 4);
    expect(find.text('Atualizado agora'), findsOneWidget);
    expect(find.text('Escanear novamente'), findsOneWidget);
    expect(config.ultimoScan, isNotNull);
  });

  testWidgets('escanear sem permissão avisa', (tester) async {
    await abrir(tester);
    armazenamento.permitido = false;
    await tester.tap(find.text('Escanear biblioteca'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Não foi possível escanear'), findsOneWidget);
    // A lista antiga continua
    expect(musicas.musicas.length, 3);
  });
}
