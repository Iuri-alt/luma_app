import 'package:material_ui/material_ui.dart';
import 'package:luma_app/theme/app_colors.dart';
import 'package:luma_app/widgets/botoes.dart';
import 'package:luma_app/widgets/icone_luma.dart';

// Mensagem no meio da tela: sem permissão, erro ou nada para mostrar
class Aviso extends StatelessWidget {
  const Aviso({
    super.key,
    required this.icone,
    required this.texto,
    this.detalhe,
    this.botao,
    this.onPressed,
  });

  final Icone icone;
  final String texto;
  final String? detalhe;
  final String? botao;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconeLuma(icone, tamanho: 40, cor: AppColors.apagado),
            const SizedBox(height: 16),
            Text(
              texto,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (detalhe != null) ...[
              const SizedBox(height: 6),
              Text(
                detalhe!,
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
              ),
            ],
            if (botao != null) ...[
              const SizedBox(height: 20),
              BotaoPilula(texto: botao!, principal: true, onPressed: onPressed),
            ],
          ],
        ),
      ),
    );
  }
}
