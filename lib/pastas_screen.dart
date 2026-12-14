import 'package:material_ui/material_ui.dart';
import 'package:luma_app/functions/luma_functions.dart';
import 'package:luma_app/functions/pastas_aparelho.dart';
import 'package:luma_app/models/musica_model.dart';
import 'package:luma_app/services/configuracoes_service.dart';
import 'package:luma_app/services/dispositivo_service.dart';
import 'package:luma_app/services/musica_service.dart';
import 'package:luma_app/theme/app_colors.dart';
import 'package:luma_app/widgets/botoes.dart';
import 'package:luma_app/widgets/icone_luma.dart';
import 'package:luma_app/widgets/linha_musica.dart';
import 'package:luma_app/widgets/linhas_biblioteca.dart';

// Escolhe o que entra na biblioteca: pastas, formatos e áudios curtos
class PastasScreen extends StatefulWidget {
  const PastasScreen({
    super.key,
    required this.musicaService,
    required this.configuracoesService,
  });

  final MusicaService musicaService;
  final ConfiguracoesService configuracoesService;

  @override
  State<PastasScreen> createState() => PastasScreenState();
}

class PastasScreenState extends State<PastasScreen> {
  bool _noCartao = false;
  // Caminhos abertos, do mais de fora para o mais de dentro
  List<String> _abertas = [];
  bool _acabouDeEscanear = false;
  List<UsoArmazenamento> _usos = [];

  // Árvore da última leitura, refeita só quando os arquivos mudam
  List<MusicaModel>? _base;
  late ({PastaAparelho interno, PastaAparelho cartao}) _arvore;

  @override
  void initState() {
    super.initState();
    _lerUso();
  }

  Future<void> _lerUso() async {
    final usos = await widget.musicaService.dispositivo.armazenamentos();
    if (mounted) setState(() => _usos = usos);
  }

  // Volta uma pasta. Devolve false se já está na raiz.
  bool subir() {
    if (_abertas.isEmpty) return false;
    setState(() => _abertas = _abertas.sublist(0, _abertas.length - 1));
    return true;
  }

  Future<void> _escanear() async {
    final certo = await widget.musicaService.escanear();
    if (!mounted) return;
    setState(() => _acabouDeEscanear = certo);
    if (certo) {
      _lerUso();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível escanear. Confira se o Luma tem acesso às '
            'suas músicas.',
          ),
        ),
      );
    }
  }

  Future<void> _marcar(List<PastaAparelho> comArquivos, bool ligar) {
    setState(() => _acabouDeEscanear = false);
    final novas = marcarPastas(
      comArquivos,
      ligar,
      widget.configuracoesService.filtros,
    );
    return widget.configuracoesService.definirFiltros(
      pastasIncluidas: novas.incluidas,
      pastasIgnoradas: novas.ignoradas,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([
            widget.musicaService,
            widget.configuracoesService,
          ]),
          builder: (context, _) => _buildTela(),
        ),
      ),
    );
  }

  Widget _buildTela() {
    final arquivos = widget.musicaService.arquivos;
    if (!identical(arquivos, _base)) {
      _base = arquivos;
      _arvore = montarPastas(arquivos);
    }
    final raiz = _noCartao ? _arvore.cartao : _arvore.interno;
    // Uma pasta aberta pode ter sumido depois de um scan: para na anterior
    var pasta = raiz;
    final trilha = [raiz.nome];
    for (final caminho in _abertas) {
      final filha = pasta.subpastas
          .where((p) => p.caminho == caminho)
          .firstOrNull;
      if (filha == null) break;
      pasta = filha;
      trilha.add(filha.nome);
    }
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            children: [
              const TituloTela('Pastas'),
              const SizedBox(height: 4),
              Text(
                'Escolha onde o app procura seus arquivos de áudio.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
              ),
              const SizedBox(height: 16),
              _buildVolumes(),
              _buildEspaco(),
              const SizedBox(height: 14),
              _buildTrilha(trilha),
              _buildListaPastas(pasta, raiz),
              const SizedBox(height: 18),
              _buildFormatos(),
              _buildIgnorarCurtos(),
            ],
          ),
        ),
        _buildRodape(),
      ],
    );
  }

  // =========================
  // INTERNO / CARTÃO SD
  // =========================
  Widget _buildVolumes() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (final (cartao, rotulo) in const [
            (false, 'Interno'),
            (true, 'Cartão SD'),
          ]) ...[
            if (cartao) const SizedBox(width: 4),
            Expanded(
              child: Semantics(
                button: true,
                selected: cartao == _noCartao,
                child: Material(
                  color: cartao == _noCartao
                      ? AppColors.segmento
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => setState(() {
                      _noCartao = cartao;
                      _abertas = [];
                    }),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 36),
                      alignment: Alignment.center,
                      child: Text(
                        rotulo,
                        style: TextStyle(
                          color: cartao == _noCartao
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // =========================
  // ESPAÇO USADO
  // =========================
  Widget _buildEspaco() {
    final uso = _usos.where((u) => u.removivel == _noCartao).firstOrNull;
    if (uso == null) return const SizedBox.shrink();
    final texto = TextStyle(color: AppColors.textSecondary, fontSize: 12);
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: formatarTamanho(uso.usado),
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const TextSpan(text: ' usados'),
                    ],
                  ),
                  style: texto,
                ),
              ),
              Text('${formatarTamanho(uso.livre)} livres', style: texto),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: uso.fracao,
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
            color: AppColors.primary,
            backgroundColor: AppColors.veu(0.1),
          ),
        ],
      ),
    );
  }

  Widget _buildTrilha(List<String> trilha) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 36),
      child: Row(
        children: [
          if (trilha.length > 1) ...[
            BotaoIcone(
              icone: Icone.voltar,
              rotulo: 'Subir uma pasta',
              lado: 32,
              tamanhoIcone: 18,
              comFundo: true,
              onPressed: subir,
            ),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text(
              trilha.join('  /  '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.textoSuave,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================
  // LISTA DE PASTAS
  // =========================
  Widget _buildListaPastas(PastaAparelho pasta, PastaAparelho raiz) {
    final linhas = [
      for (final p in pasta.subpastas) _buildPasta(p),
      // Áudios soltos ao lado das subpastas também podem ser desligados
      if (pasta.arquivos.isNotEmpty) _buildPasta(pasta, soltos: true),
    ];
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: linhas.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                _noCartao
                    ? 'Nenhum áudio encontrado em cartão SD.'
                    : 'Nenhum áudio encontrado. Toque em Escanear biblioteca.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
            )
          : Column(
              children: [
                for (final (i, linha) in linhas.indexed) ...[
                  if (i > 0)
                    Divider(height: 1, thickness: 1, color: AppColors.veu(0.06)),
                  linha,
                ],
              ],
            ),
    );
  }

  // soltos: só os arquivos direto na pasta aberta, sem as subpastas
  Widget _buildPasta(PastaAparelho pasta, {bool soltos = false}) {
    final comArquivos = soltos ? [pasta] : pasta.comArquivos.toList();
    final estado = estadoDaPasta(
      comArquivos,
      widget.configuracoesService.filtros,
    );
    final temSubpastas = !soltos && pasta.subpastas.isNotEmpty;
    final nome = soltos ? 'Arquivos nesta pasta' : pasta.nome;
    final total = soltos ? pasta.arquivos.length : pasta.totalArquivos;
    final bytes = soltos
        ? pasta.arquivos.fold(0, (soma, m) => soma + m.tamanho)
        : pasta.totalBytes;
    void alternar() => _marcar(comArquivos, estado != EstadoPasta.todas);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 0, 4),
      child: Row(
        children: [
          _CaixaMarcar(estado: estado, rotulo: nome, onTap: alternar),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: temSubpastas
                  ? () => setState(
                      () => _abertas = [..._abertas, pasta.caminho],
                    )
                  : alternar,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
                child: Row(
                  children: [
                    IconeLuma(
                      Icone.pasta,
                      cor: AppColors.destaque,
                      preenchimento: AppColors.tinta(0.16),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextosLinha(
                        titulo: nome,
                        detalhe: temSubpastas
                            ? '${contar(pasta.subpastas.length, 'subpasta')}'
                                  ' · ${contar(total, 'arquivo')}'
                            : '${contar(total, 'arquivo')}'
                                  ' · ${formatarTamanho(bytes)}',
                        tamanhoDetalhe: 12,
                      ),
                    ),
                    if (temSubpastas)
                      IconeLuma(
                        Icone.direita,
                        tamanho: 18,
                        cor: AppColors.apagado,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================
  // FORMATOS E ÁUDIOS CURTOS
  // =========================
  Widget _buildFormatos() {
    final desligados = widget.configuracoesService.filtros.formatosDesligados;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Formatos',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final formato in formatosConhecidos)
              Etiqueta(
                texto: formato,
                ligada: !desligados.contains(formato),
                alaranjada: true,
                onTap: () => widget.configuracoesService.definirFiltros(
                  formatosDesligados: desligados.contains(formato)
                      ? desligados.difference({formato})
                      : {...desligados, formato},
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildIgnorarCurtos() {
    final ligado = widget.configuracoesService.filtros.ignorarCurtos;
    void mudar(bool valor) =>
        widget.configuracoesService.definirFiltros(ignorarCurtos: valor);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => mudar(!ligado),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            const Expanded(
              child: TextosLinha(
                titulo: 'Ignorar áudios curtos',
                detalhe: 'Arquivos com menos de 30 s, como notas de voz',
                tamanhoTitulo: 14,
                tamanhoDetalhe: 12,
              ),
            ),
            const SizedBox(width: 12),
            InterruptorLuma(
              rotulo: 'Ignorar áudios curtos',
              ligado: ligado,
              onChanged: mudar,
            ),
          ],
        ),
      ),
    );
  }

  // =========================
  // RODAPÉ (total + escanear)
  // =========================
  Widget _buildRodape() {
    final musicas = widget.musicaService.musicas;
    final pastas = {for (final m in musicas) diretorioDe(m.caminho)}.length;
    final texto = TextStyle(color: AppColors.textSecondary, fontSize: 12);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 2),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.divisor)),
      ),
      child: ValueListenableBuilder(
        valueListenable: widget.musicaService.progressoScan,
        builder: (context, progresso, _) => Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: contar(pastas, 'pasta'),
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TextSpan(
                          text:
                              ' · ${contar(musicas.length, 'arquivo de áudio', 'arquivos de áudio')}',
                        ),
                      ],
                    ),
                    style: texto,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  progresso != null
                      ? 'Lendo metadados'
                      : _acabouDeEscanear
                      ? 'Atualizado agora'
                      : descreverScan(
                          widget.configuracoesService.ultimoScan,
                          DateTime.now(),
                        ),
                  style: texto,
                ),
              ],
            ),
            const SizedBox(height: 10),
            _BotaoEscanear(
              progresso: progresso,
              texto: progresso != null
                  ? 'Escaneando… ${(progresso * 100).round()}%'
                  : _acabouDeEscanear
                  ? 'Escanear novamente'
                  : 'Escanear biblioteca',
              onTap: _escanear,
            ),
          ],
        ),
      ),
    );
  }
}

class _CaixaMarcar extends StatelessWidget {
  const _CaixaMarcar({
    required this.estado,
    required this.rotulo,
    required this.onTap,
  });

  final EstadoPasta estado;
  final String rotulo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final vazia = estado == EstadoPasta.nenhuma;
    return Semantics(
      label: 'Usar $rotulo',
      checked: estado == EstadoPasta.todas,
      mixed: estado == EstadoPasta.parcial,
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: SizedBox(
          width: 44,
          height: 52,
          child: Center(
            child: Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: vazia ? Colors.transparent : AppColors.primary,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                  color: vazia ? AppColors.bordaCaixa : AppColors.primary,
                  width: 2,
                ),
              ),
              child: switch (estado) {
                EstadoPasta.nenhuma => null,
                EstadoPasta.todas => const IconeLuma(
                  Icone.check,
                  tamanho: 15,
                  cor: AppColors.sobrePrimary,
                ),
                EstadoPasta.parcial => Container(
                  width: 10,
                  height: 3,
                  decoration: BoxDecoration(
                    color: AppColors.sobrePrimary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              },
            ),
          ),
        ),
      ),
    );
  }
}

// Botão largo que se enche de cor enquanto o scan anda
class _BotaoEscanear extends StatelessWidget {
  const _BotaoEscanear({
    required this.progresso,
    required this.texto,
    required this.onTap,
  });

  final double? progresso;
  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: Material(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(999),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: progresso == null ? onTap : null,
          child: Stack(
            children: [
              Positioned.fill(
                child: AnimatedFractionallySizedBox(
                  duration: progresso == null
                      ? Duration.zero
                      : const Duration(milliseconds: 200),
                  alignment: Alignment.centerLeft,
                  widthFactor: progresso ?? 0,
                  child: const ColoredBox(color: AppColors.primaryPalida),
                ),
              ),
              Container(
                constraints: const BoxConstraints(minHeight: 52),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const IconeLuma(
                      Icone.atualizar,
                      tamanho: 18,
                      cor: AppColors.sobrePrimary,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      texto,
                      style: const TextStyle(
                        color: AppColors.sobrePrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
