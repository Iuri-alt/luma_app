import 'package:material_ui/material_ui.dart';
import 'package:luma_app/functions/luma_functions.dart';
import 'package:luma_app/models/musica_model.dart';
import 'package:luma_app/services/player_service.dart';
import 'package:luma_app/theme/app_colors.dart';
import 'package:luma_app/widgets/barras_eq.dart';
import 'package:luma_app/widgets/botoes.dart';
import 'package:luma_app/widgets/capa_widget.dart';
import 'package:luma_app/widgets/icone_luma.dart';

// Uma faixa nas listas. Segurar abre o menu; onMenu também mostra o botão "…"
// quando botaoMenu for true.
class LinhaMusica extends StatelessWidget {
  const LinhaMusica({
    super.key,
    required this.musica,
    required this.playerService,
    required this.onTap,
    required this.onMenu,
    this.botaoMenu = false,
  });

  final MusicaModel musica;
  final PlayerService playerService;
  final VoidCallback onTap;
  final VoidCallback onMenu;
  final bool botaoMenu;

  @override
  Widget build(BuildContext context) {
    // Só a linha refaz o desenho quando a música muda, não a lista toda
    return ListenableBuilder(
      listenable: playerService,
      builder: (context, _) {
        final ehAtual = playerService.atual?.id == musica.id;
        final formato = formatoDe(musica);
        return Material(
          color: ehAtual ? AppColors.tinta(0.08) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            onLongPress: onMenu,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  CapaWidget.musica(musica),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextosLinha(
                      titulo: musica.titulo,
                      detalhe: '${musica.artista} · ${musica.album}',
                      corTitulo: ehAtual ? AppColors.destaque : null,
                    ),
                  ),
                  if (ehAtual && playerService.tocando) ...[
                    const SizedBox(width: 12),
                    const BarrasEq(),
                  ],
                  if (formato.isNotEmpty) ...[
                    const SizedBox(width: 12),
                    _SeloFormato(formato),
                  ],
                  const SizedBox(width: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 34),
                    child: Text(
                      formatarDuracao(Duration(milliseconds: musica.duracao)),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  if (botaoMenu)
                    BotaoIcone(
                      icone: Icone.mais,
                      rotulo: 'Opções de ${musica.titulo}',
                      tamanhoIcone: 20,
                      cor: AppColors.apagado,
                      onPressed: onMenu,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// Título em cima, detalhe embaixo, uma linha cada
class TextosLinha extends StatelessWidget {
  const TextosLinha({
    super.key,
    required this.titulo,
    required this.detalhe,
    this.corTitulo,
    this.tamanhoTitulo = 15,
    this.tamanhoDetalhe = 13,
    this.pesoTitulo = FontWeight.w600,
  });

  final String titulo;
  final String detalhe;
  final Color? corTitulo;
  final double tamanhoTitulo;
  final double tamanhoDetalhe;
  final FontWeight pesoTitulo;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: corTitulo ?? AppColors.textPrimary,
            fontSize: tamanhoTitulo,
            fontWeight: pesoTitulo,
          ),
        ),
        Text(
          detalhe,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: tamanhoDetalhe,
          ),
        ),
      ],
    );
  }
}

class _SeloFormato extends StatelessWidget {
  const _SeloFormato(this.formato);

  final String formato;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.veu(0.08),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        formato,
        style: TextStyle(
          color: AppColors.selo,
          fontSize: 10,
          letterSpacing: 0.4,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
