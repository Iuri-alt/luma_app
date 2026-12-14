import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luma_app/reproducao_screen.dart';
import 'package:luma_app/services/configuracoes_service.dart';
import 'package:luma_app/services/dispositivo_service.dart';
import 'package:luma_app/services/equalizador_service.dart';
import 'package:luma_app/services/pasta_service.dart';
import 'package:luma_app/widgets/painel_equalizador.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

void main() {
  late PastaService pastas;
  late PlayerServiceFalso player;
  var abriuFila = false;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    pastas = PastaService();
    await pastas.carregar();
    player = PlayerServiceFalso();
  });

  Future<void> abrir(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ReproducaoScreen(
          playerService: player,
          pastaService: pastas,
          aoAbrirFila: () => abriuFila = true,
          dispositivoService: DispositivoServiceFalso(
            audio: const DetalhesAudio(taxaAmostragem: 44100, bits: 16),
          ),
          equalizadorService: EqualizadorService(
            nativo: NativoFalso(),
            configuracoes: player.configuracoesFalsas,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('sem música pede para escolher na biblioteca', (tester) async {
    await abrir(tester);
    expect(find.text('Escolha uma música na biblioteca'), findsOneWidget);
  });

  testWidgets('mostra música atual e coração favorita', (tester) async {
    await abrir(tester);
    await player.tocarFila([musicaFalsa(10, 'Something')], 0);
    await tester.pump();
    expect(find.text('Something'), findsOneWidget);
    expect(find.text('Artista'), findsOneWidget);
    await tester.tap(find.byTooltip('Favoritar'));
    await tester.pump();
    expect(pastas.ehFavorito(10), isTrue);
    expect(find.byTooltip('Desfavoritar'), findsOneWidget);
  });

  testWidgets('arrastar o slider busca só ao soltar', (tester) async {
    await abrir(tester);
    player.duracao = const Duration(minutes: 3);
    await player.tocarFila([musicaFalsa(10, 'Something')], 0);
    await tester.pump();
    final gesto = await tester.startGesture(
      tester.getCenter(find.byType(Slider)),
    );
    await gesto.moveBy(const Offset(40, 0));
    await tester.pump();
    await gesto.moveBy(const Offset(40, 0));
    await tester.pump();
    expect(player.buscas, isEmpty);
    await gesto.up();
    await tester.pump();
    expect(player.buscas.length, 1);
  });

  testWidgets('botões de aleatório e repetir mudam o modo', (tester) async {
    await abrir(tester);
    await player.tocarFila([musicaFalsa(10, 'Something')], 0);
    await tester.pump();
    await tester.tap(find.byTooltip('Ligar aleatório'));
    await tester.pump();
    expect(player.aleatorio, isTrue);
    await tester.tap(find.byTooltip('Repetir'));
    await tester.pump();
    expect(player.repetir, ModoRepetir.fila);
    await tester.tap(find.byTooltip('Repetir fila'));
    await tester.pump();
    expect(player.repetir, ModoRepetir.musica);
    expect(find.byTooltip('Repetir faixa'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('menu abre o equalizador', (tester) async {
    await abrir(tester);
    await player.tocarFila([musicaFalsa(10, 'Something')], 0);
    await tester.pump();
    await tester.tap(find.byTooltip('Mais opções'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Equalizador'));
    await tester.pumpAndSettle();
    expect(find.byType(PainelEqualizador), findsOneWidget);
    expect(find.text('Equalizador'), findsOneWidget);
  });

  testWidgets('A seguir abre a fila e o rodapé mostra o formato', (
    tester,
  ) async {
    await abrir(tester);
    await player.tocarFila([
      musicaFalsa(10, 'Something', caminho: '/storage/emulated/0/Music/a.flac'),
    ], 0);
    await tester.pump();
    await tester.pump();
    expect(find.text('/Interno/Music'), findsOneWidget);
    expect(find.text('FLAC · 16-bit / 44,1 kHz'), findsOneWidget);
    await tester.tap(find.text('Fim da fila'));
    expect(abriuFila, isTrue);
  });

  testWidgets('cabe em tela pequena e com letra grande', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await abrir(tester);
    await player.tocarFila([musicaFalsa(10, 'Something')], 0);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
