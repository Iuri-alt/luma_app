import 'package:material_ui/material_ui.dart';
import 'package:luma_app/functions/luma_functions.dart';
import 'package:luma_app/services/configuracoes_service.dart';
import 'package:luma_app/services/equalizador_service.dart';
import 'package:luma_app/services/musica_service.dart';
import 'package:luma_app/theme/app_colors.dart';
import 'package:luma_app/widgets/botoes.dart';
import 'package:luma_app/widgets/icone_luma.dart';
import 'package:luma_app/widgets/linhas_biblioteca.dart';
import 'package:luma_app/widgets/painel_equalizador.dart';

class ConfigScreen extends StatefulWidget {
  const ConfigScreen({
    super.key,
    required this.configuracoesService,
    required this.musicaService,
    required this.equalizadorService,
  });

  final ConfiguracoesService configuracoesService;
  final MusicaService musicaService;
  final EqualizadorService equalizadorService;

  @override
  State<ConfigScreen> createState() => _ConfigScreenState();
}

class _ConfigScreenState extends State<ConfigScreen> {
  // Controla se o EQ está expandido ou não.
  bool _eqExpandido = false;

  // Texto do armazenamento ocupado pelas músicas (null = calculando)
  String? _armazenamento;

  @override
  void initState() {
    super.initState();
    // Recalcula quando a biblioteca termina de ler (ex.: permissão liberada)
    widget.musicaService.addListener(_atualizarArmazenamento);
    _atualizarArmazenamento();
  }

  @override
  void dispose() {
    widget.musicaService.removeListener(_atualizarArmazenamento);
    super.dispose();
  }

  Future<void> _atualizarArmazenamento() async {
    String texto;
    try {
      final musicas = await widget.musicaService.buscarMusicas();
      final total = musicas.fold<int>(0, (soma, m) => soma + m.tamanho);
      final rotulo = musicas.length == 1 ? 'música' : 'músicas';
      texto = '${musicas.length} $rotulo · ${formatarTamanho(total)}';
    } catch (_) {
      texto = 'Indisponível';
    }
    if (mounted) setState(() => _armazenamento = texto);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.configuracoesService,
      builder: (context, _) => _buildTela(),
    );
  }

  Widget _buildTela() {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: BotaoIcone(
                icone: Icone.voltar,
                rotulo: 'Voltar',
                comFundo: true,
                onPressed: () => Navigator.maybePop(context),
              ),
            ),
            const SizedBox(height: 12),
            const TituloTela('Configurações'),
            const SizedBox(height: 16),
            Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _buildEqTile(),
                  _divider(),
                  _buildThemeTile(),
                  _divider(),
                  _buildArmazenamentoTile(),
                  _divider(),
                  _buildLicencasTile(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider() =>
      Divider(height: 1, thickness: 1, color: AppColors.veu(0.06));

  // Ícone, nome e algo à direita
  Widget _buildLinha({
    required Icone icone,
    required String titulo,
    required Widget lateral,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              IconeLuma(icone, cor: AppColors.destaque),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  titulo,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              lateral,
            ],
          ),
        ),
      ),
    );
  }

  Widget _textoLateral(String texto) => Text(
    texto,
    style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
  );

  // =========================
  // EQ — expansível (accordion)
  // =========================
  Widget _buildEqTile() {
    return Column(
      children: [
        _buildLinha(
          icone: Icone.equalizador,
          titulo: 'Equalizador',
          onTap: () => setState(() => _eqExpandido = !_eqExpandido),
          lateral: AnimatedRotation(
            turns: _eqExpandido ? 0.5 : 0,
            duration: const Duration(milliseconds: 200),
            child: IconeLuma(Icone.baixo, tamanho: 18, cor: AppColors.apagado),
          ),
        ),
        if (_eqExpandido)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: PainelEqualizador(
              equalizadorService: widget.equalizadorService,
            ),
          ),
      ],
    );
  }

  // =========================
  // TEMA — claro ou escuro
  // =========================
  Widget _buildThemeTile() {
    final config = widget.configuracoesService;
    return _buildLinha(
      icone: Icone.lua,
      titulo: 'Tema',
      onTap: () => config.definirTemaEscuro(!config.temaEscuro),
      lateral: Row(
        children: [
          _textoLateral(config.temaEscuro ? 'Escuro' : 'Claro'),
          const SizedBox(width: 10),
          InterruptorLuma(
            rotulo: 'Tema escuro',
            ligado: config.temaEscuro,
            onChanged: config.definirTemaEscuro,
          ),
        ],
      ),
    );
  }

  // =========================
  // ARMAZENAMENTO — total ocupado pelas músicas
  // =========================
  Widget _buildArmazenamentoTile() {
    return _buildLinha(
      icone: Icone.disco,
      titulo: 'Armazenamento',
      lateral: _textoLateral(_armazenamento ?? '...'),
    );
  }

  Widget _buildLicencasTile() {
    return _buildLinha(
      icone: Icone.alerta,
      titulo: 'Licenças',
      onTap: () => showLicensePage(context: context, applicationName: 'Luma'),
      lateral: IconeLuma(Icone.direita, tamanho: 18, cor: AppColors.apagado),
    );
  }
}
