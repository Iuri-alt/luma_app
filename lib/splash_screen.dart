import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:luma_app/theme/app_colors.dart';

// Logo animado na abertura; depois troca para a tela principal.
// O quadrado aparece, as barras crescem uma a uma, pulam como um equalizador
// e param no desenho do logo.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.proximaTela});

  // Quem monta a tela seguinte é o main.dart, que tem os services
  final WidgetBuilder proximaTela;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _duracao = Duration(seconds: 2);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _duracao,
  );

  Animation<double> _trecho(double inicio, double fim, Curve curva) =>
      CurvedAnimation(
        parent: _controller,
        curve: Interval(inicio, fim, curve: curva),
      );

  late final _aparecer = _trecho(0, 0.15, Curves.easeOut);
  late final _escala = Tween(
    begin: 0.6,
    end: 1.0,
  ).animate(_trecho(0, 0.28, Curves.easeOutBack));
  late final _nome = _trecho(0.36, 0.58, Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    _iniciarApp();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Quem pede menos animação no aparelho vê o logo já pronto
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (!_controller.isAnimating && _controller.value == 0) {
      _controller.forward();
    }
  }

  Future<void> _iniciarApp() async {
    await Future<void>.delayed(_duracao);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder<void>(
        pageBuilder: (context, _, _) => widget.proximaTela(context),
        transitionDuration: const Duration(milliseconds: 350),
        transitionsBuilder: (_, animacao, _, filho) =>
            FadeTransition(opacity: animacao, child: filho),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FadeTransition(
              opacity: _aparecer,
              child: ScaleTransition(
                scale: _escala,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.tinta(0.4),
                        blurRadius: 70,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: Semantics(
                    label: 'Luma',
                    image: true,
                    child: CustomPaint(
                      size: const Size.square(120),
                      painter: PintorLogo(_controller),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            FadeTransition(
              opacity: _nome,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0, 0.5),
                  end: Offset.zero,
                ).animate(_nome),
                child: ExcludeSemantics(
                  child: Text(
                    'Luma',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 34,
                      letterSpacing: -1.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Mesmo desenho de lib/assets/luma_logo.png (640x640), com barras que se mexem
class PintorLogo extends CustomPainter {
  PintorLogo(this.tempo) : super(repaint: tempo);

  final Animation<double> tempo;

  static const _base = 536.0;
  static const _largura = 68.0;
  // Esquerda e altura final de cada barra
  static const _barras = [
    (104.0, 136.0),
    (208.0, 296.0),
    (312.0, 208.0),
    (416.0, 80.0),
  ];

  // Altura da barra em relação à final: cresce, pula e vai parando em 1
  static double alturaRelativa(int barra, double t) {
    final inicio = 0.14 + barra * 0.06;
    final subida = Curves.easeOutBack.transform(
      ((t - inicio) / 0.22).clamp(0.0, 1.0),
    );
    final pulo = ((t - inicio - 0.22) / (0.92 - inicio - 0.22)).clamp(0.0, 1.0);
    final forca = 0.45 * math.sin(pulo * math.pi) * (1 - pulo * 0.5);
    return subida + forca * math.sin(pulo * math.pi * (5 + barra % 3));
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(28)),
      Paint()..color = const Color(0xFFEC3013),
    );
    canvas.scale(size.width / 640);
    for (final (i, (esquerda, altura)) in _barras.indexed) {
      final atual = altura * alturaRelativa(i, tempo.value);
      canvas.drawRect(
        Rect.fromLTWH(esquerda, _base - atual, _largura, atual),
        Paint()
          ..color = i == 3 ? const Color(0xFFF29282) : const Color(0xFFF2F2F2),
      );
    }
  }

  @override
  bool shouldRepaint(PintorLogo antigo) => antigo.tempo != tempo;
}
