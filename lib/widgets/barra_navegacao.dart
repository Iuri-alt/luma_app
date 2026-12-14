import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:luma_app/theme/app_colors.dart';
import 'package:luma_app/widgets/icone_luma.dart';

// As quatro abas de baixo. "Fila" abre por cima, por isso nunca fica acesa.
class BarraNavegacao extends StatelessWidget {
  const BarraNavegacao({super.key, required this.atual, required this.onTap});

  static const biblioteca = 0;
  static const buscar = 1;
  static const fila = 2;
  static const pastas = 3;

  static const _abas = [
    (Icone.biblioteca, 'Biblioteca'),
    (Icone.buscar, 'Buscar'),
    (Icone.fila, 'Fila'),
    (Icone.pasta, 'Pastas'),
  ];

  final int atual;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final borda = MediaQuery.viewPaddingOf(context).bottom;
    return Material(
      color: AppColors.background,
      child: Padding(
        padding: EdgeInsets.only(bottom: math.max(borda, 12)),
        child: Row(
          children: [
            for (final (i, (icone, rotulo)) in _abas.indexed)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == atual,
                  child: InkResponse(
                    onTap: () => onTap(i),
                    radius: 44,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: _item(icone, rotulo, i == atual),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _item(Icone icone, String rotulo, bool ligado) {
    final cor = ligado ? AppColors.primary : AppColors.apagado;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconeLuma(icone, tamanho: 24, cor: cor),
        const SizedBox(height: 4),
        Text(
          rotulo,
          style: TextStyle(
            color: cor,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
