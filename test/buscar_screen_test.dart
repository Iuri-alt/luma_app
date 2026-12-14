import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luma_app/buscar_screen.dart';
import 'package:luma_app/models/album_dispositivo_model.dart';
import 'package:luma_app/services/pasta_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

void main() {
  late PlayerServiceFalso player;

  Future<void> abrir(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final pastas = PastaService();
    await pastas.carregar();
    await pastas.criar('Zé no carro');
    player = PlayerServiceFalso();
    await tester.pumpWidget(
      MaterialApp(
        home: BuscarScreen(
          musicaService: MusicaServiceFalso(
            albuns: [
              AlbumDispositivoModel(
                id: 1,
                nome: 'Abbey Road',
                artista: 'The Beatles',
                quantidadeMusicas: 1,
              ),
            ],
            musicas: [
              musicaFalsa(1, 'Avôhai', artista: 'Zé Ramalho'),
              musicaFalsa(2, 'Zero'),
            ],
          ),
          pastaService: pastas,
          playerService: player,
          aoAbrirPlayer: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('acha músicas, artistas e playlists sem acento', (tester) async {
    await abrir(tester);
    expect(find.text('O que você quer ouvir?'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'ze');
    await tester.pumpAndSettle();
    expect(find.text('Zé Ramalho'), findsOneWidget);
    expect(find.text('Zé no carro'), findsOneWidget);
    expect(find.text('Zero'), findsOneWidget);
    expect(find.text('Abbey Road'), findsNothing);
    await tester.tap(find.text('Zero'));
    expect(player.atual!.id, 2);
  });

  testWidgets('sem resultado avisa e limpar volta ao começo', (tester) async {
    await abrir(tester);
    await tester.enterText(find.byType(TextField), 'xyzw');
    await tester.pumpAndSettle();
    expect(find.text('Nada encontrado'), findsOneWidget);
    await tester.tap(find.byTooltip('Limpar busca'));
    await tester.pumpAndSettle();
    expect(find.text('O que você quer ouvir?'), findsOneWidget);
  });
}
