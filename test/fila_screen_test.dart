import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luma_app/fila_screen.dart';
import 'package:luma_app/services/configuracoes_service.dart';
import 'package:luma_app/services/player_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

void main() {
  late PlayerService player;

  Future<void> abrir(WidgetTester tester, {int musicas = 4}) async {
    SharedPreferences.setMockInitialValues({});
    player = PlayerService(
      player: AudioPlayerFalso(),
      configuracoes: ConfiguracoesService(),
    );
    await player.tocarFila([
      for (var i = 1; i <= musicas; i++) musicaFalsa(i, 'Faixa $i'),
    ], 0);
    await tester.pumpWidget(
      MaterialApp(home: FilaScreen(playerService: player)),
    );
    await tester.pump();
  }

  // O PlayerService tem um Timer que precisa parar antes do teste acabar
  Future<void> fechar(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    player.dispose();
  }

  testWidgets('mostra a atual, as próximas e o total', (tester) async {
    await abrir(tester);
    expect(find.text('TOCANDO AGORA'), findsOneWidget);
    expect(find.text('3 faixas · 9 min'), findsOneWidget);
    expect(find.text('Faixa 4'), findsOneWidget);
    await fechar(tester);
  });

  testWidgets('remover, tocar e limpar', (tester) async {
    await abrir(tester);
    await tester.tap(find.byTooltip('Tirar Faixa 2 da fila'));
    await tester.pumpAndSettle();
    expect(find.text('Faixa 2'), findsNothing);
    await tester.tap(find.text('Faixa 3'));
    await tester.pump();
    expect(player.atual!.id, 3);
    await tester.tap(find.text('Limpar'));
    await tester.pumpAndSettle();
    expect(find.text('Nada na fila'), findsOneWidget);
    expect(player.atual!.id, 3);
    await fechar(tester);
  });

  testWidgets('arrastar pela alça muda a ordem', (tester) async {
    await abrir(tester);
    final gesto = await tester.startGesture(
      tester.getCenter(find.bySemanticsLabel('Arrastar Faixa 2')),
    );
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 10; i++) {
      await gesto.moveBy(const Offset(0, 8));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await gesto.up();
    await tester.pumpAndSettle();
    expect([for (final m in player.proximas) m.id], [3, 2, 4]);
    await fechar(tester);
  });

  testWidgets('aleatório e repetir mudam de texto e estado', (tester) async {
    await abrir(tester);
    await tester.tap(find.text('Repetir'));
    await tester.pump();
    expect(find.text('Repetir fila'), findsOneWidget);
    await tester.tap(find.text('Aleatório'));
    await tester.pump();
    expect(player.aleatorio, isTrue);
    await fechar(tester);
  });
}
