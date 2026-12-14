import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:luma_app/services/player_service.dart';
import 'package:luma_app/theme/app_colors.dart';
import 'package:luma_app/widgets/botoes.dart';
import 'package:luma_app/widgets/capa_widget.dart';
import 'package:luma_app/widgets/icone_luma.dart';
import 'package:luma_app/widgets/linha_musica.dart';

// Caixa flutuante com a linha de progresso embaixo, usada no mini player e
// nos controles da Fila
class CaixaPlayer extends StatelessWidget {
  const CaixaPlayer({
    super.key,
    required this.playerService,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(8),
  });

  final PlayerService playerService;
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final raio = BorderRadius.circular(16);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        borderRadius: raio,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: AppColors.escuro ? 0.5 : 0.15),
            offset: const Offset(0, 10),
            blurRadius: 30,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: raio,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Material(
            color: AppColors.miniPlayer,
            child: InkWell(
              onTap: onTap,
              child: Stack(
                children: [
                  Padding(padding: padding, child: child),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 0,
                    child: ConstrutorPosicao(
                      playerService: playerService,
                      builder: (context, posicao, total) =>
                          LinearProgressIndicator(
                            value: fracaoDe(posicao, total),
                            minHeight: 2,
                            color: AppColors.primary,
                            backgroundColor: AppColors.veu(0.12),
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

double fracaoDe(Duration posicao, Duration total) =>
    total.inMilliseconds == 0
    ? 0
    : (posicao.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);

// Refaz só o que depende da posição da música, sem mexer no resto da tela
class ConstrutorPosicao extends StatefulWidget {
  const ConstrutorPosicao({
    super.key,
    required this.playerService,
    required this.builder,
  });

  final PlayerService playerService;
  final Widget Function(BuildContext, Duration posicao, Duration total) builder;

  @override
  State<ConstrutorPosicao> createState() => _ConstrutorPosicaoState();
}

class _ConstrutorPosicaoState extends State<ConstrutorPosicao> {
  late final Stream<Duration> _posicao = widget.playerService.posicao;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration>(
      stream: _posicao,
      initialData: widget.playerService.posicaoAgora,
      builder: (context, snapshot) {
        final total = widget.playerService.duracaoAtual;
        final posicao = snapshot.data ?? Duration.zero;
        return widget.builder(
          context,
          posicao > total ? total : posicao,
          total,
        );
      },
    );
  }
}

// Música atual em cima da navegação. Some quando não há nada na fila.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({
    super.key,
    required this.playerService,
    required this.onAbrir,
  });

  final PlayerService playerService;
  final VoidCallback onAbrir;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: playerService,
      builder: (context, _) {
        final musica = playerService.atual;
        if (musica == null) return const SizedBox.shrink();
        return CaixaPlayer(
          playerService: playerService,
          onTap: onAbrir,
          child: Row(
            children: [
              CapaWidget.musica(musica, tamanho: 44),
              const SizedBox(width: 12),
              Expanded(
                child: TextosLinha(
                  titulo: musica.titulo,
                  detalhe: musica.artista,
                  tamanhoTitulo: 14,
                  tamanhoDetalhe: 12,
                  pesoTitulo: FontWeight.w700,
                ),
              ),
              BotaoIcone(
                icone: playerService.tocando ? Icone.pausar : Icone.tocar,
                rotulo: playerService.tocando ? 'Pausar' : 'Tocar',
                lado: 44,
                onPressed: playerService.alternarPlayPause,
              ),
              BotaoIcone(
                icone: Icone.proxima,
                rotulo: 'Próxima',
                lado: 44,
                onPressed: playerService.proxima,
              ),
            ],
          ),
        );
      },
    );
  }
}
