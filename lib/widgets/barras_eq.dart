import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:luma_app/theme/app_colors.dart';

// Três barras pulando ao lado da música que está tocando
class BarrasEq extends StatefulWidget {
  const BarrasEq({super.key, this.altura = 14});

  final double altura;

  @override
  State<BarrasEq> createState() => _BarrasEqState();
}

class _BarrasEqState extends State<BarrasEq>
    with SingleTickerProviderStateMixin {
  // Duração e atraso de cada barra, em segundos
  static const _barras = [(0.9, 0.0), (0.7, 0.2), (1.1, 0.1)];
  // Tempo em que as três voltam juntas ao começo (0.9, 0.7 e 1.1)
  static const _ciclo = 69.3;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 69300),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Quem pede menos animação no aparelho vê as barras paradas
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // 0.3 nas pontas do ciclo e 1 no meio, com curva suave
  double _escala(double duracao, double atraso) {
    final t = (_controller.value * _ciclo - atraso) / duracao;
    return 0.3 + 0.7 * (1 - math.cos(t * 2 * math.pi)) / 2;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Tocando',
      child: RepaintBoundary(
        child: SizedBox(
          width: 13,
          height: widget.altura,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final (duracao, atraso) in _barras)
                  Container(
                    width: 3,
                    height: widget.altura * _escala(duracao, atraso),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
