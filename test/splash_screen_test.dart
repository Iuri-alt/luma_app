import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luma_app/splash_screen.dart';

void main() {
  Widget app({bool semAnimacao = false}) => MaterialApp(
    builder: (context, filho) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: semAnimacao),
      child: filho!,
    ),
    home: SplashScreen(
      proximaTela: (_) => const Scaffold(body: Text('principal')),
    ),
  );

  double opacidadeDoNome(WidgetTester tester) => tester
      .widget<FadeTransition>(
        find
            .ancestor(
              of: find.text('Luma'),
              matching: find.byType(FadeTransition),
            )
            .first,
      )
      .opacity
      .value;

  testWidgets('anima o logo e depois abre a próxima tela', (tester) async {
    await tester.pumpWidget(app());
    expect(opacidadeDoNome(tester), 0);
    expect(find.text('principal'), findsNothing);
    await tester.pump(const Duration(milliseconds: 1500));
    expect(opacidadeDoNome(tester), 1);

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('principal'), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
  });

  testWidgets('com animações reduzidas mostra o logo pronto', (tester) async {
    await tester.pumpWidget(app(semAnimacao: true));
    expect(opacidadeDoNome(tester), 1);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('principal'), findsOneWidget);
  });

  test('barras começam em zero, não ficam negativas e param no logo', () {
    for (var barra = 0; barra < 4; barra++) {
      expect(PintorLogo.alturaRelativa(barra, 0), closeTo(0, 1e-9));
      expect(PintorLogo.alturaRelativa(barra, 1), closeTo(1, 1e-9));
      for (var t = 0.0; t <= 1; t += 0.01) {
        final altura = PintorLogo.alturaRelativa(barra, t);
        expect(altura, inInclusiveRange(-1e-9, 1.75));
      }
    }
  });
}
