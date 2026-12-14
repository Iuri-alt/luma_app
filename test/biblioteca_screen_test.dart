import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luma_app/biblioteca_screen.dart';
import 'package:luma_app/models/album_dispositivo_model.dart';
import 'package:luma_app/services/configuracoes_service.dart';
import 'package:luma_app/services/pasta_service.dart';
import 'package:luma_app/widgets/botoes.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

AlbumDispositivoModel _album(int id, String nome) => AlbumDispositivoModel(
  id: id,
  nome: nome,
  artista: 'Artista',
  quantidadeMusicas: 2,
);

Future<PastaService> _pastas() async {
  SharedPreferences.setMockInitialValues({});
  final s = PastaService();
  await s.carregar();
  return s;
}

Future<void> _abrir(
  WidgetTester tester,
  PastaService pastas, {
  MusicaServiceFalso? musicas,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: BibliotecaScreen(
        musicaService:
            musicas ??
            MusicaServiceFalso(
              albuns: [_album(1, 'Abbey Road'), _album(2, 'Zé Ramalho')],
            ),
        pastaService: pastas,
        playerService: PlayerServiceFalso(),
        configuracoesService: ConfiguracoesService(),
        aoAbrirPlayer: () {},
        aoAbrirBusca: () {},
        aoAbrirConfig: () {},
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _aba(WidgetTester tester, String nome) async {
  await tester.ensureVisible(find.widgetWithText(Etiqueta, nome));
  await tester.tap(find.widgetWithText(Etiqueta, nome));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('cada aba mostra o seu conteúdo', (tester) async {
    final pastas = await _pastas();
    await pastas.criar('Treino');
    await _abrir(
      tester,
      pastas,
      musicas: MusicaServiceFalso(
        albuns: [_album(1, 'Abbey Road'), _album(2, 'Zé Ramalho')],
        musicas: [
          musicaFalsa(1, 'Uma', caminho: '/storage/emulated/0/Music/FLAC/a.flac'),
          musicaFalsa(2, 'Duas', artista: 'Outro'),
        ],
      ),
    );
    expect(find.text('2 faixas'), findsOneWidget);
    expect(find.text('FLAC'), findsOneWidget);
    expect(find.text('Tocar tudo'), findsOneWidget);

    await _aba(tester, 'Álbuns');
    expect(find.text('2 álbuns'), findsOneWidget);
    expect(find.text('Abbey Road'), findsOneWidget);

    await _aba(tester, 'Artistas');
    expect(find.text('2 artistas'), findsOneWidget);
    expect(find.text('Artista · 1 faixa'), findsNWidgets(2));

    await _aba(tester, 'Pastas');
    expect(find.text('Interno / … / FLAC'), findsOneWidget);

    await _aba(tester, 'Playlists');
    expect(find.text('Favoritos'), findsOneWidget);
    expect(find.text('Treino'), findsOneWidget);
  });

  testWidgets('ordem escolhida muda a lista', (tester) async {
    await _abrir(
      tester,
      await _pastas(),
      musicas: MusicaServiceFalso(
        musicas: [
          musicaFalsa(1, 'Zebra', adicionadaEm: 2),
          musicaFalsa(2, 'Abelha', adicionadaEm: 1),
        ],
      ),
    );
    double topo(String t) => tester.getTopLeft(find.text(t)).dy;
    expect(topo('Zebra'), lessThan(topo('Abelha')));
    await tester.tap(find.text('Adicionadas recentemente'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nome'));
    await tester.pumpAndSettle();
    expect(topo('Abelha'), lessThan(topo('Zebra')));
  });

  testWidgets('cria playlist pelo diálogo e recusa vazio', (tester) async {
    await _abrir(tester, await _pastas());
    await tester.tap(find.byTooltip('Nova playlist'));
    await tester.pumpAndSettle();
    final criar = find.widgetWithText(TextButton, 'Criar');
    expect(tester.widget<TextButton>(criar).onPressed, isNull);
    await tester.enterText(find.byType(TextField).last, '   ');
    await tester.pump();
    expect(tester.widget<TextButton>(criar).onPressed, isNull);
    await tester.enterText(find.byType(TextField).last, 'Foco');
    await tester.pump();
    await tester.tap(criar);
    await tester.pumpAndSettle();
    expect(find.text('Foco'), findsOneWidget);
  });

  testWidgets('excluir playlist pede confirmação', (tester) async {
    final pastas = await _pastas();
    await pastas.criar('Velha');
    await _abrir(tester, pastas);
    await _aba(tester, 'Playlists');
    await tester.tap(find.byTooltip('Opções de Velha'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();
    expect(find.text('Excluir playlist?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Excluir'));
    await tester.pumpAndSettle();
    expect(find.text('Velha'), findsNothing);
    expect(pastas.playlists, isEmpty);
  });

  testWidgets('adicionar álbum inteiro cria playlist com as músicas', (
    tester,
  ) async {
    final pastas = await _pastas();
    final musicas = MusicaServiceFalso();
    await _abrir(tester, pastas, musicas: musicas);
    await _aba(tester, 'Álbuns');
    await tester.longPress(find.text('Abbey Road'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar à playlist'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Nova playlist'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Do Álbum');
    await tester.pump();
    await tester.tap(find.widgetWithText(TextButton, 'Criar'));
    await tester.pumpAndSettle();
    final playlist = pastas.playlists.firstWhere((p) => p.nome == 'Do Álbum');
    expect(playlist.musicas.map((m) => m.id), musicas.musicas.map((m) => m.id));
  });

  testWidgets('permissão negada mostra botão', (tester) async {
    final musicas = MusicaServiceFalso(permitido: false);
    await _abrir(tester, await _pastas(), musicas: musicas);
    expect(find.text('Permitir acesso'), findsOneWidget);
    musicas.permitido = true;
    await tester.tap(find.text('Permitir acesso'));
    await tester.pumpAndSettle();
    expect(find.text('Come Together'), findsOneWidget);
  });

  testWidgets('permissão negada de novo explica como liberar', (tester) async {
    await _abrir(
      tester,
      await _pastas(),
      musicas: MusicaServiceFalso(permitido: false),
    );
    expect(find.textContaining('Configurações'), findsNothing);
    await tester.tap(find.text('Permitir acesso'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Configurações'), findsOneWidget);
  });

  testWidgets('erro ao ler músicas mostra tentar de novo', (tester) async {
    final musicas = MusicaServiceFalso(falhar: true);
    await _abrir(tester, await _pastas(), musicas: musicas);
    expect(find.text('Não foi possível ler suas músicas'), findsOneWidget);
    musicas.falhar = false;
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();
    expect(find.text('Come Together'), findsOneWidget);
  });

  testWidgets('puxar para baixo atualiza a lista', (tester) async {
    final musicas = MusicaServiceFalso();
    await _abrir(tester, await _pastas(), musicas: musicas);
    expect(find.text('Help!'), findsNothing);
    musicas.musicas = [...musicas.musicas, musicaFalsa(11, 'Help!')];
    await tester.fling(find.text('Come Together'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Help!'), findsOneWidget);
    expect(find.text('2 faixas'), findsOneWidget);
  });
}
