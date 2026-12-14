import 'package:material_ui/material_ui.dart';
import 'package:luma_app/functions/luma_functions.dart';
import 'package:luma_app/lista_musicas_screen.dart';
import 'package:luma_app/services/musica_service.dart';
import 'package:luma_app/services/pasta_service.dart';
import 'package:luma_app/services/player_service.dart';
import 'package:luma_app/theme/app_colors.dart';
import 'package:luma_app/widgets/aviso.dart';
import 'package:luma_app/widgets/botoes.dart';
import 'package:luma_app/widgets/capa_widget.dart';
import 'package:luma_app/widgets/icone_luma.dart';
import 'package:luma_app/widgets/linha_musica.dart';
import 'package:luma_app/widgets/linhas_biblioteca.dart';
import 'package:luma_app/widgets/menu_musica.dart';

// Procura em músicas, artistas, álbuns e playlists de uma vez
class BuscarScreen extends StatefulWidget {
  const BuscarScreen({
    super.key,
    required this.musicaService,
    required this.pastaService,
    required this.playerService,
    required this.aoAbrirPlayer,
    this.foco,
  });

  final MusicaService musicaService;
  final PastaService pastaService;
  final PlayerService playerService;
  final VoidCallback aoAbrirPlayer;
  final FocusNode? foco;

  @override
  State<BuscarScreen> createState() => _BuscarScreenState();
}

class _BuscarScreenState extends State<BuscarScreen> {
  final _texto = TextEditingController();

  @override
  void initState() {
    super.initState();
    _texto.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _abrir(OrigemLista origem) {
    FocusScope.of(context).unfocus();
    abrirListaMusicas(
      context,
      origem: origem,
      musicaService: widget.musicaService,
      pastaService: widget.pastaService,
      playerService: widget.playerService,
      aoAbrirPlayer: widget.aoAbrirPlayer,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 10, 20, 14),
              child: TituloTela('Buscar'),
            ),
            _buildCampo(),
            Expanded(
              child: ListenableBuilder(
                listenable: Listenable.merge([
                  widget.musicaService,
                  widget.pastaService,
                ]),
                builder: (context, _) => _buildResultado(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCampo() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: TextField(
        controller: _texto,
        focusNode: widget.foco,
        textInputAction: TextInputAction.search,
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          hintText: 'Música, artista, álbum ou playlist',
          hintStyle: TextStyle(color: AppColors.textSecondary),
          filled: true,
          fillColor: AppColors.surface,
          contentPadding: const EdgeInsets.symmetric(vertical: 13),
          prefixIcon: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: IconeLuma(
                Icone.buscar,
                tamanho: 20,
                cor: AppColors.textSecondary,
              ),
            ),
          ),
          suffixIcon: _texto.text.isEmpty
              ? null
              : BotaoIcone(
                  icone: Icone.fechar,
                  rotulo: 'Limpar busca',
                  tamanhoIcone: 18,
                  cor: AppColors.textSecondary,
                  onPressed: _texto.clear,
                ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  // =========================
  // RESULTADO
  // =========================
  Widget _buildResultado() {
    final busca = normalizarTexto(_texto.text.trim());
    if (busca.isEmpty) {
      return const Aviso(
        icone: Icone.buscar,
        texto: 'O que você quer ouvir?',
        detalhe: 'Procure pelo nome, com ou sem acento.',
      );
    }
    bool combina(String nome) => normalizarTexto(nome).contains(busca);

    final todas = widget.musicaService.musicas;
    final musicas = todas.where((m) => combina(m.titulo)).toList();
    final artistas = agruparMusicas(todas, (m) => m.artista)
      ..removeWhere((nome, _) => !combina(nome));
    final albuns = widget.musicaService.albuns
        .where((a) => combina(a.nome))
        .toList();
    final playlists = [
      widget.pastaService.favoritos,
      ...widget.pastaService.playlists,
    ].where((p) => combina(p.nome)).toList();

    if (musicas.isEmpty &&
        artistas.isEmpty &&
        albuns.isEmpty &&
        playlists.isEmpty) {
      return const Aviso(
        icone: Icone.buscar,
        texto: 'Nada encontrado',
        detalhe: 'Tente outro nome ou menos letras.',
      );
    }

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        if (playlists.isNotEmpty)
          _secao('Playlists', playlists.length, (i) {
            final p = playlists[i];
            return Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: CartaoBiblioteca(
                icone: p.ehFavoritos
                    ? const IconeLuma(
                        Icone.coracao,
                        tamanho: 20,
                        cor: AppColors.primary,
                        preenchimento: AppColors.primary,
                      )
                    : IconeLuma(
                        Icone.fila,
                        tamanho: 20,
                        cor: AppColors.destaque,
                      ),
                titulo: p.nome,
                detalhe: contar(p.musicas.length, 'música'),
                onTap: () => _abrir(OrigemPlaylist(p.id)),
              ),
            );
          }),
        if (artistas.isNotEmpty)
          _secao('Artistas', artistas.length, (i) {
            final artista = artistas.entries.elementAt(i);
            return LinhaArtista(
              nome: artista.key,
              quantidade: artista.value.length,
              onTap: () => _abrir(OrigemArtista(artista.key)),
            );
          }),
        if (albuns.isNotEmpty)
          _secao('Álbuns', albuns.length, (i) {
            final album = albuns[i];
            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _abrir(OrigemAlbum(album)),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    CapaWidget.album(album, raio: 8),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextosLinha(
                        titulo: album.nome,
                        detalhe:
                            '${album.artista} · '
                            '${contar(album.quantidadeMusicas, 'faixa')}',
                      ),
                    ),
                    IconeLuma(
                      Icone.direita,
                      tamanho: 18,
                      cor: AppColors.apagado,
                    ),
                  ],
                ),
              ),
            );
          }),
        if (musicas.isNotEmpty)
          _secao('Músicas', musicas.length, (i) {
            return LinhaMusica(
              musica: musicas[i],
              playerService: widget.playerService,
              onTap: () => widget.playerService.tocarDaLista(musicas, i),
              onMenu: () => abrirMenuMusica(
                context,
                musica: musicas[i],
                pastaService: widget.pastaService,
                playerService: widget.playerService,
              ),
            );
          }),
        const SliverToBoxAdapter(child: SizedBox(height: 12)),
      ],
    );
  }

  Widget _secao(String titulo, int quantidade, Widget Function(int) item) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      sliver: SliverList.builder(
        itemCount: quantidade + 1,
        itemBuilder: (context, i) => i == 0
            ? Padding(
                padding: const EdgeInsets.fromLTRB(8, 18, 8, 8),
                child: Text(
                  titulo,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              )
            : item(i - 1),
      ),
    );
  }
}
