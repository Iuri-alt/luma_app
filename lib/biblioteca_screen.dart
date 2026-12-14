import 'package:material_ui/material_ui.dart';
import 'package:luma_app/functions/luma_functions.dart';
import 'package:luma_app/functions/pastas_aparelho.dart';
import 'package:luma_app/lista_musicas_screen.dart';
import 'package:luma_app/models/album_dispositivo_model.dart';
import 'package:luma_app/models/musica_model.dart';
import 'package:luma_app/models/pasta_model.dart';
import 'package:luma_app/services/configuracoes_service.dart';
import 'package:luma_app/services/musica_service.dart';
import 'package:luma_app/services/pasta_service.dart';
import 'package:luma_app/services/player_service.dart';
import 'package:luma_app/theme/app_colors.dart';
import 'package:luma_app/widgets/aviso.dart';
import 'package:luma_app/widgets/botoes.dart';
import 'package:luma_app/widgets/capa_widget.dart';
import 'package:luma_app/widgets/dialogo_nome_playlist.dart';
import 'package:luma_app/widgets/folha_opcoes.dart';
import 'package:luma_app/widgets/icone_luma.dart';
import 'package:luma_app/widgets/linha_musica.dart';
import 'package:luma_app/widgets/linhas_biblioteca.dart';
import 'package:luma_app/widgets/menu_musica.dart';

enum _Aba {
  musicas('Músicas'),
  albuns('Álbuns'),
  artistas('Artistas'),
  pastas('Pastas'),
  playlists('Playlists');

  const _Aba(this.rotulo);
  final String rotulo;
}

class BibliotecaScreen extends StatefulWidget {
  const BibliotecaScreen({
    super.key,
    required this.musicaService,
    required this.pastaService,
    required this.playerService,
    required this.configuracoesService,
    required this.aoAbrirPlayer,
    required this.aoAbrirBusca,
    required this.aoAbrirConfig,
  });

  final MusicaService musicaService;
  final PastaService pastaService;
  final PlayerService playerService;
  final ConfiguracoesService configuracoesService;
  final VoidCallback aoAbrirPlayer;
  final VoidCallback aoAbrirBusca;
  final VoidCallback aoAbrirConfig;

  @override
  State<BibliotecaScreen> createState() => _BibliotecaScreenState();
}

class _BibliotecaScreenState extends State<BibliotecaScreen> {
  _Aba _aba = _Aba.musicas;
  final _chavesAbas = {for (final aba in _Aba.values) aba: GlobalKey()};
  bool _carregando = true;
  bool _permitido = false;
  bool _falhou = false;
  // Já pediu e foi negado (ex.: "não perguntar de novo")
  bool _negadoDeNovo = false;

  // Última ordenação, refeita só quando a lista ou a ordem mudam
  List<MusicaModel>? _base;
  OrdemBiblioteca? _ordemUsada;
  List<MusicaModel> _ordenadas = [];

  OrdemBiblioteca get _ordem => widget.configuracoesService.ordem;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  // -----------------------------------------------------
  // AÇÃO: ler músicas da memória do celular
  // -----------------------------------------------------
  // silencioso: puxar para atualizar (a lista continua na tela enquanto lê)
  Future<void> _carregar({
    bool tentativa = false,
    bool silencioso = false,
  }) async {
    setState(() {
      _carregando = !silencioso;
      _falhou = false;
    });
    widget.musicaService.recarregar();
    try {
      final permitido = await widget.musicaService.garantirPermissao();
      if (permitido) {
        await widget.musicaService.buscarAlbuns();
        // Restaura a música que estava tocando antes do app ser encerrado
        // (todos os arquivos: a fila pode ter música fora da biblioteca)
        await widget.playerService.restaurarUltimaFila(
          widget.musicaService.arquivos,
        );
      }
      if (!mounted) return;
      setState(() {
        _permitido = permitido;
        _negadoDeNovo = tentativa && !permitido;
      });
    } catch (_) {
      if (mounted) setState(() => _falhou = true);
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  List<MusicaModel> _musicasOrdenadas() {
    final base = widget.musicaService.musicas;
    if (!identical(base, _base) || _ordem != _ordemUsada) {
      _base = base;
      _ordemUsada = _ordem;
      _ordenadas = ordenarMusicas(base, _ordem);
    }
    return _ordenadas;
  }

  // Em "recentes" vale a ordem das músicas; senão, o nome
  List<T> _porNome<T>(Iterable<T> itens, String Function(T) nome) {
    final lista = itens.toList();
    if (_ordem == OrdemBiblioteca.recentes) return lista;
    return lista..sort(
      (a, b) => normalizarTexto(nome(a)).compareTo(normalizarTexto(nome(b))),
    );
  }

  List<AlbumDispositivoModel> _albunsOrdenados() {
    final albuns = widget.musicaService.albuns;
    if (_ordem != OrdemBiblioteca.recentes) {
      return _porNome(
        albuns,
        (a) => _ordem == OrdemBiblioteca.artista
            ? '${a.artista} ${a.nome}'
            : a.nome,
      );
    }
    final posicao = <int?, int>{};
    for (final (i, m) in _musicasOrdenadas().indexed) {
      posicao.putIfAbsent(m.albumId, () => i);
    }
    final ultima = posicao.length + _ordenadas.length;
    return albuns..sort(
      (a, b) =>
          (posicao[a.id] ?? ultima).compareTo(posicao[b.id] ?? ultima),
    );
  }

  // =========================
  // AÇÕES
  // =========================
  void _abrirLista(OrigemLista origem) {
    abrirListaMusicas(
      context,
      origem: origem,
      musicaService: widget.musicaService,
      pastaService: widget.pastaService,
      playerService: widget.playerService,
      aoAbrirPlayer: widget.aoAbrirPlayer,
    );
  }

  // Troca a aba e rola a fileira até ela aparecer inteira
  void _escolherAba(_Aba aba) {
    setState(() => _aba = aba);
    final contexto = _chavesAbas[aba]!.currentContext;
    if (contexto == null) return;
    Scrollable.ensureVisible(
      contexto,
      alignment: 0.5,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  Future<void> _novaPlaylist() async {
    final nome = await pedirNomePlaylist(context);
    if (nome == null) return;
    await widget.pastaService.criar(nome);
    if (mounted) _escolherAba(_Aba.playlists);
  }

  Future<void> _escolherOrdem() async {
    final ordem = await mostrarOpcoes(context, titulo: 'Ordenar por', [
      for (final o in OrdemBiblioteca.values)
        Opcao(
          o,
          o == _ordem ? Icone.check : Icone.ordenar,
          o.rotulo,
          marcada: o == _ordem,
        ),
    ]);
    if (ordem != null) await widget.configuracoesService.definirOrdem(ordem);
  }

  // Adiciona todas as músicas do álbum de uma vez a uma playlist
  Future<void> _abrirMenuAlbum(AlbumDispositivoModel album) async {
    final musicas = widget.musicaService.musicasDoAlbum(
      widget.musicaService.musicas,
      album.id,
    );
    final escolha = await mostrarOpcoes(context, titulo: album.nome, const [
      Opcao('tocar', Icone.tocar, 'Tocar álbum'),
      Opcao('playlist', Icone.listaMais, 'Adicionar à playlist'),
    ]);
    if (!mounted) return;
    if (escolha == 'tocar') {
      await widget.playerService.tocarFila(musicas, 0);
    } else if (escolha == 'playlist') {
      await adicionarAPlaylist(context, widget.pastaService, musicas);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: _carregando
                  ? const Center(child: CircularProgressIndicator())
                  : _falhou
                  ? Aviso(
                      icone: Icone.alerta,
                      texto: 'Não foi possível ler suas músicas',
                      botao: 'Tentar de novo',
                      onPressed: _carregar,
                    )
                  : !_permitido
                  ? Aviso(
                      icone: Icone.pasta,
                      texto: 'O Luma precisa de acesso às suas músicas',
                      detalhe: _negadoDeNovo
                          ? 'Se o pedido não aparecer, libere em Configurações '
                                '> Apps > Luma > Permissões > Música e áudio.'
                          : null,
                      botao: 'Permitir acesso',
                      onPressed: () => _carregar(tentativa: true),
                    )
                  : ListenableBuilder(
                      listenable: Listenable.merge([
                        widget.musicaService,
                        widget.pastaService,
                        widget.configuracoesService,
                      ]),
                      builder: (context, _) => _buildConteudo(),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================
  // BARRA SUPERIOR
  // =========================
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
      child: Row(
        children: [
          Tooltip(
            message: 'Configurações',
            child: Semantics(
              button: true,
              child: Material(
                color: AppColors.primary,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: widget.aoAbrirConfig,
                  child: const SizedBox.square(
                    dimension: 34,
                    child: Center(
                      child: Text(
                        'L',
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          color: AppColors.sobrePrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(child: TituloTela('Biblioteca')),
          BotaoIcone(
            icone: Icone.buscar,
            rotulo: 'Buscar na biblioteca',
            onPressed: widget.aoAbrirBusca,
          ),
          BotaoIcone(
            icone: Icone.adicionar,
            rotulo: 'Nova playlist',
            tamanhoIcone: 24,
            onPressed: _novaPlaylist,
          ),
        ],
      ),
    );
  }

  Widget _buildConteudo() {
    final musicas = _musicasOrdenadas();
    // Cada aba: o que conta na linha da ordem e os itens
    final (String contagem, List<Widget> itens) = switch (_aba) {
      _Aba.musicas => (
        contar(musicas.length, 'faixa'),
        [_buildMusicas(musicas)],
      ),
      _Aba.albuns => _buildAlbuns(),
      _Aba.artistas => _buildArtistas(musicas),
      _Aba.pastas => _buildPastas(musicas),
      _Aba.playlists => _buildPlaylists(),
    };
    return Column(
      children: [
        const SizedBox(height: 14),
        _buildAbas(),
        const SizedBox(height: 8),
        _buildOrdem(contagem),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.primary,
            backgroundColor: AppColors.surface,
            onRefresh: () => _carregar(silencioso: true),
            child: CustomScrollView(
              // Cada aba lembra onde parou
              key: PageStorageKey(_aba),
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                ...itens,
                const SliverToBoxAdapter(child: SizedBox(height: 12)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAbas() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          for (final aba in _Aba.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Etiqueta(
                key: _chavesAbas[aba],
                texto: aba.rotulo,
                ligada: aba == _aba,
                onTap: () => _escolherAba(aba),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOrdem(String contagem) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: _escolherOrdem,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconeLuma(
                        Icone.ordenar,
                        tamanho: 16,
                        cor: AppColors.textoSuave,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _ordem.rotulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.textoSuave,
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
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Text(
              contagem,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _vazio(String texto, String detalhe) => SliverFillRemaining(
    hasScrollBody: false,
    child: Aviso(icone: Icone.musica, texto: texto, detalhe: detalhe),
  );

  Widget _semMusicas() => _vazio(
    'Nenhuma música por aqui',
    'Confira em Pastas onde o app procura seus arquivos.',
  );

  // =========================
  // ABA MÚSICAS
  // =========================
  Widget _buildMusicas(List<MusicaModel> musicas) {
    if (musicas.isEmpty) return _semMusicas();
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      sliver: SliverList.builder(
        itemCount: musicas.length + 1,
        itemBuilder: (context, i) {
          if (i == 0) {
            return BotoesTocar(
              playerService: widget.playerService,
              musicas: musicas,
            );
          }
          final musica = musicas[i - 1];
          return LinhaMusica(
            musica: musica,
            playerService: widget.playerService,
            onTap: () => widget.playerService.tocarDaLista(musicas, i - 1),
            onMenu: () => abrirMenuMusica(
              context,
              musica: musica,
              pastaService: widget.pastaService,
              playerService: widget.playerService,
            ),
          );
        },
      ),
    );
  }

  // =========================
  // ABA ÁLBUNS
  // =========================
  (String, List<Widget>) _buildAlbuns() {
    final albuns = _albunsOrdenados();
    final contagem = contar(albuns.length, 'álbum', 'álbuns');
    if (albuns.isEmpty) return (contagem, [_semMusicas()]);
    return (
      contagem,
      [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          sliver: SliverLayoutBuilder(
            builder: (context, limites) {
              final colunas = (limites.crossAxisExtent / 220).ceil().clamp(
                2,
                6,
              );
              final lado =
                  (limites.crossAxisExtent - 14 * (colunas - 1)) / colunas;
              return SliverGrid.builder(
                itemCount: albuns.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: colunas,
                  mainAxisSpacing: 20,
                  crossAxisSpacing: 14,
                  mainAxisExtent:
                      lado + 10 + MediaQuery.textScalerOf(context).scale(36),
                ),
                itemBuilder: (context, i) => _buildAlbum(albuns[i], lado),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAlbum(AlbumDispositivoModel album, double lado) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _abrirLista(OrigemAlbum(album)),
      onLongPress: () => _abrirMenuAlbum(album),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CapaWidget.album(album, tamanho: lado, rotulos: true),
          const SizedBox(height: 8),
          TextosLinha(
            titulo: album.nome,
            detalhe:
                '${album.artista} · ${contar(album.quantidadeMusicas, 'faixa')}',
            tamanhoTitulo: 14,
            tamanhoDetalhe: 12,
          ),
        ],
      ),
    );
  }

  // =========================
  // ABA ARTISTAS
  // =========================
  (String, List<Widget>) _buildArtistas(List<MusicaModel> musicas) {
    final grupos = agruparMusicas(musicas, (m) => m.artista);
    final nomes = _porNome(grupos.keys, (n) => n);
    return (
      contar(nomes.length, 'artista'),
      [
        if (nomes.isEmpty)
          _semMusicas()
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            sliver: SliverList.builder(
              itemCount: nomes.length,
              itemBuilder: (context, i) => LinhaArtista(
                nome: nomes[i],
                quantidade: grupos[nomes[i]]!.length,
                onTap: () => _abrirLista(OrigemArtista(nomes[i])),
              ),
            ),
          ),
      ],
    );
  }

  // =========================
  // ABA PASTAS
  // =========================
  (String, List<Widget>) _buildPastas(List<MusicaModel> musicas) {
    final grupos = agruparMusicas(musicas, (m) => diretorioDe(m.caminho));
    final pastas = _porNome(grupos.keys, nomeDoDiretorio);
    return (
      contar(pastas.length, 'pasta'),
      [
        if (pastas.isEmpty)
          _semMusicas()
        else
          _cartoes(pastas.length, (i) {
            final pasta = pastas[i];
            return CartaoBiblioteca(
              icone: IconeLuma(
                Icone.pasta,
                tamanho: 20,
                cor: AppColors.destaque,
              ),
              titulo: nomeDoDiretorio(pasta),
              detalhe: caminhoCurto(pasta),
              lateral: contar(grupos[pasta]!.length, 'faixa'),
              onTap: () => _abrirLista(OrigemDiretorio(pasta)),
            );
          }),
      ],
    );
  }

  Widget _cartoes(int quantidade, Widget Function(int) construir) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      sliver: SliverList.separated(
        itemCount: quantidade,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (_, i) => construir(i),
      ),
    );
  }

  // =========================
  // ABA PLAYLISTS
  // =========================
  (String, List<Widget>) _buildPlaylists() {
    final favoritos = widget.pastaService.favoritos;
    final playlists = _porNome(
      // A última criada primeiro
      widget.pastaService.playlists.reversed,
      (p) => p.nome,
    );
    return (
      contar(playlists.length + 1, 'playlist'),
      [
        _cartoes(playlists.length + 1, (i) {
          final pasta = i == 0 ? favoritos : playlists[i - 1];
          return CartaoBiblioteca(
            icone: i == 0
                ? const IconeLuma(
                    Icone.coracao,
                    tamanho: 20,
                    cor: AppColors.primary,
                    preenchimento: AppColors.primary,
                  )
                : IconeLuma(Icone.fila, tamanho: 20, cor: AppColors.destaque),
            titulo: pasta.nome,
            detalhe: contar(pasta.musicas.length, 'música'),
            onTap: () => _abrirLista(OrigemPlaylist(pasta.id)),
            onMenu: i == 0 ? null : () => _abrirMenuPlaylist(pasta),
          );
        }),
      ],
    );
  }

  // =========================
  // MENU DA PLAYLIST (renomear, excluir)
  // =========================
  Future<void> _abrirMenuPlaylist(PastaModel pasta) async {
    final escolha = await mostrarOpcoes(context, titulo: pasta.nome, const [
      Opcao('renomear', Icone.editar, 'Renomear'),
      Opcao('excluir', Icone.excluir, 'Excluir'),
    ]);
    if (!mounted) return;

    if (escolha == 'renomear') {
      final nome = await pedirNomePlaylist(
        context,
        titulo: 'Renomear playlist',
        acao: 'Salvar',
        inicial: pasta.nome,
      );
      if (nome != null) await widget.pastaService.renomear(pasta.id, nome);
    } else if (escolha == 'excluir') {
      final confirmar = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Excluir playlist?'),
          content: Text(
            '"${pasta.nome}" será apagada. As músicas continuam no celular.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                'Cancelar',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                'Excluir',
                style: TextStyle(
                  color: AppColors.destaque,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
      if (confirmar == true) await widget.pastaService.excluir(pasta.id);
    }
  }
}
