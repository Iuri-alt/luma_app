import 'package:material_ui/material_ui.dart';
import 'package:luma_app/functions/luma_functions.dart';
import 'package:luma_app/models/musica_model.dart';
import 'package:luma_app/reproducao_screen.dart' show rotuloRepetir;
import 'package:luma_app/services/configuracoes_service.dart';
import 'package:luma_app/services/player_service.dart';
import 'package:luma_app/theme/app_colors.dart';
import 'package:luma_app/widgets/barras_eq.dart';
import 'package:luma_app/widgets/botoes.dart';
import 'package:luma_app/widgets/capa_widget.dart';
import 'package:luma_app/widgets/icone_luma.dart';
import 'package:luma_app/widgets/linha_musica.dart';
import 'package:luma_app/widgets/mini_player.dart';

// O que toca agora e o que vem depois. Arrastar muda a ordem.
class FilaScreen extends StatelessWidget {
  const FilaScreen({super.key, required this.playerService});

  final PlayerService playerService;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: ListenableBuilder(
        listenable: playerService,
        builder: (context, _) {
          final musica = playerService.atual;
          final proximas = playerService.proximas;
          return Stack(
            children: [
              Positioned.fill(
                child: BrilhoCapa(
                  musica: musica,
                  centroY: 0,
                  larguraRaio: 1,
                  alturaRaio: 0.4,
                  fim: 0.8,
                ),
              ),
              SafeArea(
                minimum: const EdgeInsets.only(bottom: 16),
                child: Column(
                  children: [
                    _buildCabecalho(context),
                    Expanded(
                      child: CustomScrollView(
                        slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            sliver: SliverList.list(
                              children: [
                                if (musica != null) _buildAtual(musica),
                                _buildModos(),
                                _buildTitulo(proximas),
                              ],
                            ),
                          ),
                          if (proximas.isEmpty)
                            SliverToBoxAdapter(child: _buildVazia())
                          else
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(20, 0, 16, 12),
                              sliver: _buildProximas(proximas),
                            ),
                        ],
                      ),
                    ),
                    if (musica != null) _buildControles(),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // =========================
  // CABEÇALHO
  // =========================
  Widget _buildCabecalho(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          children: [
            BotaoIcone(
              icone: Icone.baixo,
              rotulo: 'Fechar',
              comFundo: true,
              onPressed: () => Navigator.maybePop(context),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  'Fila',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 22,
                    letterSpacing: -0.44,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            BotaoPilula(
              texto: 'Limpar',
              compacto: true,
              onPressed: playerService.limparFila,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAtual(MusicaModel musica) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.veu(0.07),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.veu(0.08)),
      ),
      child: Row(
        children: [
          CapaWidget.musica(musica, tamanho: 56, raio: 10),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TOCANDO AGORA',
                  style: TextStyle(
                    color: AppColors.destaque,
                    fontSize: 10,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextosLinha(
                  titulo: musica.titulo,
                  detalhe: musica.artista,
                  tamanhoTitulo: 16,
                  pesoTitulo: FontWeight.w700,
                ),
              ],
            ),
          ),
          if (playerService.tocando) ...[
            const SizedBox(width: 12),
            const BarrasEq(altura: 16),
            const SizedBox(width: 4),
          ],
        ],
      ),
    );
  }

  // =========================
  // ALEATÓRIO E REPETIR
  // =========================
  Widget _buildModos() {
    final repetir = playerService.repetir;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: _BotaoModo(
              icone: Icone.aleatorio,
              texto: 'Aleatório',
              ligado: playerService.aleatorio,
              onTap: playerService.alternarAleatorio,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _BotaoModo(
              icone: Icone.repetir,
              texto: rotuloRepetir(repetir),
              ligado: repetir != ModoRepetir.desligado,
              onTap: playerService.alternarRepetir,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitulo(List<MusicaModel> proximas) {
    final ms = proximas.fold(0, (soma, m) => soma + m.duracao);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text(
              'A seguir',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            '${contar(proximas.length, 'faixa')} · ${(ms / 60000).round()} min',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildVazia() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Nada na fila',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Toque numa faixa da biblioteca para adicioná-la.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
          ),
        ],
      ),
    );
  }

  // =========================
  // PRÓXIMAS
  // =========================
  Widget _buildProximas(List<MusicaModel> proximas) {
    // A mesma música pode estar duas vezes: a chave conta as repetições
    final vistas = <int, int>{};
    final chaves = [
      for (final m in proximas)
        ValueKey((m.id, vistas.update(m.id, (n) => n + 1, ifAbsent: () => 0))),
    ];
    return SliverReorderableList(
      itemCount: proximas.length,
      onReorderItem: playerService.moverProxima,
      proxyDecorator: (filho, _, _) => Material(
        color: AppColors.segmento,
        elevation: 8,
        borderRadius: BorderRadius.circular(12),
        child: filho,
      ),
      itemBuilder: (context, i) {
        final musica = proximas[i];
        return Material(
          key: chaves[i],
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => playerService.tocarProxima(i),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  CapaWidget.musica(musica, tamanho: 46),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextosLinha(
                      titulo: musica.titulo,
                      detalhe:
                          '${musica.artista} · '
                          '${formatarDuracao(Duration(milliseconds: musica.duracao))}',
                    ),
                  ),
                  const SizedBox(width: 8),
                  BotaoIcone(
                    icone: Icone.remover,
                    rotulo: 'Tirar ${musica.titulo} da fila',
                    lado: 36,
                    tamanhoIcone: 18,
                    cor: AppColors.apagado,
                    onPressed: () => playerService.removerProxima(i),
                  ),
                  ReorderableDragStartListener(
                    index: i,
                    child: Semantics(
                      container: true,
                      label: 'Arrastar ${musica.titulo}',
                      child: Container(
                        width: 36,
                        height: 44,
                        color: Colors.transparent,
                        alignment: Alignment.center,
                        child: IconeLuma(
                          Icone.arrastar,
                          tamanho: 20,
                          cor: AppColors.apagado,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // =========================
  // CONTROLES
  // =========================
  Widget _buildControles() {
    return CaixaPlayer(
      playerService: playerService,
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: ConstrutorPosicao(
              playerService: playerService,
              builder: (context, posicao, total) => Text(
                '${formatarDuracao(posicao)} / ${formatarDuracao(total)}',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          BotaoIcone(
            icone: Icone.anterior,
            rotulo: 'Anterior',
            lado: 44,
            onPressed: playerService.anterior,
          ),
          const SizedBox(width: 6),
          BotaoTocar(
            tocando: playerService.tocando,
            lado: 46,
            tamanhoIcone: 20,
            onPressed: playerService.alternarPlayPause,
          ),
          const SizedBox(width: 6),
          BotaoIcone(
            icone: Icone.proxima,
            rotulo: 'Próxima',
            lado: 44,
            onPressed: playerService.proxima,
          ),
        ],
      ),
    );
  }
}

class _BotaoModo extends StatelessWidget {
  const _BotaoModo({
    required this.icone,
    required this.texto,
    required this.ligado,
    required this.onTap,
  });

  final Icone icone;
  final String texto;
  final bool ligado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cor = ligado ? AppColors.destaque : AppColors.textPrimary;
    return Semantics(
      button: true,
      toggled: ligado,
      child: Material(
        color: ligado ? AppColors.tinta(0.16) : AppColors.veu(0.07),
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconeLuma(icone, tamanho: 16, cor: cor),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    texto,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: cor,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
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
