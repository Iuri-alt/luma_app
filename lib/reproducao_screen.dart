import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:luma_app/functions/luma_functions.dart';
import 'package:luma_app/functions/pastas_aparelho.dart';
import 'package:luma_app/models/musica_model.dart';
import 'package:luma_app/services/configuracoes_service.dart';
import 'package:luma_app/services/dispositivo_service.dart';
import 'package:luma_app/services/equalizador_service.dart';
import 'package:luma_app/services/pasta_service.dart';
import 'package:luma_app/services/player_service.dart';
import 'package:luma_app/theme/app_colors.dart';
import 'package:luma_app/widgets/aviso.dart';
import 'package:luma_app/widgets/botoes.dart';
import 'package:luma_app/widgets/capa_widget.dart';
import 'package:luma_app/widgets/folha_opcoes.dart';
import 'package:luma_app/widgets/icone_luma.dart';
import 'package:luma_app/widgets/menu_musica.dart';
import 'package:luma_app/widgets/mini_player.dart';
import 'package:luma_app/widgets/painel_equalizador.dart';

class ReproducaoScreen extends StatefulWidget {
  const ReproducaoScreen({
    super.key,
    required this.playerService,
    required this.pastaService,
    required this.equalizadorService,
    required this.aoAbrirFila,
    this.dispositivoService = const DispositivoService(),
  });

  final PlayerService playerService;
  final PastaService pastaService;
  final EqualizadorService equalizadorService;
  final DispositivoService dispositivoService;
  final VoidCallback aoAbrirFila;

  @override
  State<ReproducaoScreen> createState() => _ReproducaoScreenState();
}

class _ReproducaoScreenState extends State<ReproducaoScreen> {
  // Posição enquanto o dedo arrasta o slider (null = não arrastando)
  double? _arrastando;
  // Dados técnicos da música atual, lidos do arquivo
  DetalhesAudio? _detalhes;
  int? _detalhesDe;

  @override
  void initState() {
    super.initState();
    widget.playerService.addListener(_lerDetalhes);
    _lerDetalhes();
  }

  @override
  void dispose() {
    widget.playerService.removeListener(_lerDetalhes);
    super.dispose();
  }

  Future<void> _lerDetalhes() async {
    final musica = widget.playerService.atual;
    if (musica == null || musica.id == _detalhesDe) return;
    _detalhesDe = musica.id;
    _detalhes = null;
    final lidos = await widget.dispositivoService.detalhes(musica.caminho);
    if (mounted && _detalhesDe == musica.id) setState(() => _detalhes = lidos);
  }

  Future<void> _abrirMenu(MusicaModel musica) async {
    final escolha = await mostrarOpcoes(context, titulo: musica.titulo, [
      Opcao(
        'eq',
        Icone.equalizador,
        'Equalizador',
        marcada: widget.equalizadorService.ligado,
      ),
      const Opcao('playlist', Icone.listaMais, 'Adicionar à playlist'),
    ]);
    if (!mounted) return;
    if (escolha == 'eq') {
      _abrirEqualizador();
    } else if (escolha == 'playlist') {
      await adicionarAPlaylist(context, widget.pastaService, [musica]);
    }
  }

  void _abrirEqualizador() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Equalizador',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 22,
                  letterSpacing: -0.44,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              PainelEqualizador(equalizadorService: widget.equalizadorService),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: ListenableBuilder(
        listenable: Listenable.merge([
          widget.playerService,
          widget.pastaService,
        ]),
        builder: (context, _) {
          final musica = widget.playerService.atual;
          return GestureDetector(
            // Arrastar para baixo fecha, como a seta
            onVerticalDragEnd: (d) {
              if ((d.primaryVelocity ?? 0) > 500) Navigator.maybePop(context);
            },
            child: Stack(
              children: [
                Positioned.fill(
                  child: BrilhoCapa(
                    musica: musica,
                    centroY: 0.18,
                    larguraRaio: 1.2,
                    alturaRaio: 0.7,
                    fim: 0.7,
                  ),
                ),
                SafeArea(
                  child: Column(
                    children: [
                      _buildCabecalho(musica),
                      Expanded(
                        child: musica == null
                            ? const Aviso(
                                icone: Icone.musica,
                                texto: 'Escolha uma música na biblioteca',
                              )
                            : _buildCorpo(musica),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // =========================
  // CABEÇALHO
  // =========================
  Widget _buildCabecalho(MusicaModel? musica) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(
          children: [
            BotaoIcone(
              icone: Icone.baixo,
              rotulo: 'Fechar',
              comFundo: true,
              onPressed: () => Navigator.maybePop(context),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: musica == null
                  ? const SizedBox.shrink()
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const _Sobrelinha('Tocando da pasta'),
                        Text(
                          caminhoAmigavel(diretorioDe(musica.caminho)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                            height: 1.25,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
            ),
            const SizedBox(width: 8),
            if (musica == null)
              const SizedBox(width: 40)
            else
              BotaoIcone(
                icone: Icone.mais,
                rotulo: 'Mais opções',
                comFundo: true,
                onPressed: () => _abrirMenu(musica),
              ),
          ],
        ),
      ),
    );
  }

  // =========================
  // CORPO
  // =========================
  // A capa usa o que sobra de altura; em tela muito baixa, rola.
  Widget _buildCorpo(MusicaModel musica) {
    return LayoutBuilder(
      builder: (context, limites) {
        // Altura de tudo que não é a capa, com folga para fonte maior
        final resto = 290 + MediaQuery.textScalerOf(context).scale(82);
        final lado = math.min(
          limites.maxWidth - 48,
          math.max(limites.maxHeight - resto, 140.0),
        );
        return SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: limites.maxHeight),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 18),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    children: [
                      _buildCapa(musica, lado),
                      const SizedBox(height: 28),
                      _buildInfo(musica),
                      const SizedBox(height: 13),
                      _buildProgresso(),
                      const SizedBox(height: 14),
                      _buildControles(),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Column(
                      children: [
                        _buildASeguir(),
                        const SizedBox(height: 12),
                        _buildRodape(musica),
                      ],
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

  Widget _buildCapa(MusicaModel musica, double lado) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: EstiloCapa.daMusica(musica).brilho,
            offset: const Offset(0, 24),
            blurRadius: 60,
            spreadRadius: -10,
          ),
          const BoxShadow(
            color: Color(0x80000000),
            offset: Offset(0, 8),
            blurRadius: 24,
          ),
        ],
      ),
      child: CapaWidget.musica(
        musica,
        tamanho: lado,
        raio: 24,
        rotulos: true,
        ano: _detalhes?.ano,
      ),
    );
  }

  // =========================
  // INFORMAÇÕES DA MÚSICA
  // =========================
  Widget _buildInfo(MusicaModel musica) {
    final favorito = widget.pastaService.ehFavorito(musica.id);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                musica.titulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 26,
                  height: 1.12,
                  letterSpacing: -0.52,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                musica.artista,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 16,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        BotaoIcone(
          icone: Icone.coracao,
          rotulo: favorito ? 'Desfavoritar' : 'Favoritar',
          lado: 44,
          tamanhoIcone: 26,
          cor: favorito ? AppColors.primary : AppColors.textPrimary,
          preenchimento: favorito ? AppColors.primary : null,
          onPressed: () => widget.pastaService.alternarFavorito(musica),
        ),
      ],
    );
  }

  // =========================
  // PROGRESSO
  // =========================
  Widget _buildProgresso() {
    final tempo = TextStyle(
      color: AppColors.textSecondary,
      fontSize: 12,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return ConstrutorPosicao(
      playerService: widget.playerService,
      builder: (context, tocado, total) {
        final fracao = _arrastando ?? fracaoDe(tocado, total);
        // Enquanto arrasta, o tempo mostra onde vai soltar
        final atual = _arrastando == null ? tocado : total * fracao;
        return Column(
          children: [
            SizedBox(
              height: 32,
              child: SliderTheme(
                data: SliderThemeData(
                  activeTrackColor: AppColors.textPrimary,
                  inactiveTrackColor: AppColors.veu(0.14),
                  disabledActiveTrackColor: AppColors.textPrimary,
                  disabledInactiveTrackColor: AppColors.veu(0.14),
                  disabledThumbColor: AppColors.textPrimary,
                  thumbColor: AppColors.textPrimary,
                  overlayColor: AppColors.veu(0.08),
                  trackHeight: 4,
                  trackShape: const _TrilhaFina(),
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 7,
                    disabledThumbRadius: 7,
                    elevation: 3,
                  ),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 16,
                  ),
                ),
                child: Slider(
                  padding: EdgeInsets.zero,
                  value: fracao,
                  semanticFormatterCallback: (valor) =>
                      formatarDuracao(total * valor),
                  onChanged: total == Duration.zero
                      ? null
                      : (valor) => setState(() => _arrastando = valor),
                  onChangeEnd: (valor) {
                    setState(() => _arrastando = null);
                    widget.playerService.irPara(total * valor);
                  },
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(formatarDuracao(atual), style: tempo),
                Text('-${formatarDuracao(total - atual)}', style: tempo),
              ],
            ),
          ],
        );
      },
    );
  }

  // =========================
  // CONTROLES
  // =========================
  Widget _buildControles() {
    final player = widget.playerService;
    final repetir = player.repetir;
    Color ligado(bool valor) =>
        valor ? AppColors.primary : AppColors.textSecondary;
    final controles = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        BotaoIcone(
          icone: Icone.aleatorio,
          rotulo: player.aleatorio ? 'Desligar aleatório' : 'Ligar aleatório',
          lado: 44,
          cor: ligado(player.aleatorio),
          onPressed: player.alternarAleatorio,
        ),
        BotaoIcone(
          icone: Icone.anterior,
          rotulo: 'Anterior',
          lado: 56,
          tamanhoIcone: 30,
          onPressed: player.anterior,
        ),
        BotaoTocar(
          tocando: player.tocando,
          comSombra: true,
          onPressed: player.alternarPlayPause,
        ),
        BotaoIcone(
          icone: Icone.proxima,
          rotulo: 'Próxima',
          lado: 56,
          tamanhoIcone: 30,
          onPressed: player.proxima,
        ),
        BotaoIcone(
          icone: Icone.repetir,
          rotulo: rotuloRepetir(repetir),
          lado: 44,
          cor: ligado(repetir != ModoRepetir.desligado),
          selo: repetir == ModoRepetir.musica ? '1' : null,
          onPressed: player.alternarRepetir,
        ),
      ],
    );
    // Em tela estreita os botões encolhem juntos em vez de estourar
    return LayoutBuilder(
      builder: (context, limites) => FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: math.max(limites.maxWidth, 300),
          child: controles,
        ),
      ),
    );
  }

  // =========================
  // A SEGUIR (abre a fila)
  // =========================
  Widget _buildASeguir() {
    final seguinte = widget.playerService.aSeguir;
    final raio = BorderRadius.circular(16);
    return Semantics(
      button: true,
      hint: 'Abre a fila',
      child: Material(
        color: AppColors.veu(0.06),
        shape: RoundedRectangleBorder(
          borderRadius: raio,
          side: BorderSide(color: AppColors.veu(0.06)),
        ),
        child: InkWell(
          borderRadius: raio,
          onTap: widget.aoAbrirFila,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                if (seguinte != null) ...[
                  CapaWidget.musica(seguinte, tamanho: 40),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _Sobrelinha('A seguir'),
                      Text(
                        seguinte == null
                            ? 'Fim da fila'
                            : '${seguinte.titulo} · ${seguinte.artista}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                IconeLuma(Icone.fila, cor: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRodape(MusicaModel musica) {
    return Row(
      children: [
        IconeLuma(Icone.aparelho, tamanho: 16, cor: AppColors.destaque),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Este aparelho',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.destaque,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.veu(0.08),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            descreverTecnica(musica, _detalhes),
            style: TextStyle(
              color: AppColors.textoSuave,
              fontSize: 11,
              letterSpacing: 0.22,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

String rotuloRepetir(ModoRepetir modo) => switch (modo) {
  ModoRepetir.desligado => 'Repetir',
  ModoRepetir.fila => 'Repetir fila',
  ModoRepetir.musica => 'Repetir faixa',
};

// Texto pequeno em maiúsculas em cima de outro
class _Sobrelinha extends StatelessWidget {
  const _Sobrelinha(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Text(
      texto.toUpperCase(),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: AppColors.textSecondary,
        fontSize: 10,
        letterSpacing: 1.4,
      ),
    );
  }
}

// Trilha do mesmo tamanho dos dois lados (a padrão engrossa a parte tocada)
class _TrilhaFina extends RoundedRectSliderTrackShape {
  const _TrilhaFina();

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
    double additionalActiveTrackHeight = 0,
  }) {
    super.paint(
      context,
      offset,
      parentBox: parentBox,
      sliderTheme: sliderTheme,
      enableAnimation: enableAnimation,
      textDirection: textDirection,
      thumbCenter: thumbCenter,
      secondaryOffset: secondaryOffset,
      isDiscrete: isDiscrete,
      isEnabled: isEnabled,
      additionalActiveTrackHeight: 0,
    );
  }
}
