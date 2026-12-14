import 'package:material_ui/material_ui.dart';
import 'package:luma_app/theme/app_colors.dart';
import 'package:luma_app/widgets/icone_luma.dart';

class Opcao<T> {
  const Opcao(this.valor, this.icone, this.texto, {this.marcada = false});

  final T valor;
  final Icone icone;
  final String texto;
  // Mostra o ícone preenchido de laranja
  final bool marcada;
}

// Menu que sobe de baixo. Devolve o valor escolhido ou null se fechar.
Future<T?> mostrarOpcoes<T>(
  BuildContext context,
  List<Opcao<T>> opcoes, {
  String? titulo,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          if (titulo != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Text(
                titulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          for (final o in opcoes)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              leading: IconeLuma(
                o.icone,
                cor: o.marcada ? AppColors.primary : AppColors.textSecondary,
                preenchimento: o.marcada && o.icone == Icone.coracao
                    ? AppColors.primary
                    : null,
              ),
              title: Text(
                o.texto,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () => Navigator.pop(context, o.valor),
            ),
        ],
      ),
    ),
  );
}
