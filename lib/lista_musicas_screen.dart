import 'package:material_ui/material_ui.dart';
import 'package:luma_app/functions/luma_functions.dart';
import 'package:luma_app/functions/pastas_aparelho.dart';
import 'package:luma_app/models/album_dispositivo_model.dart';
import 'package:luma_app/models/musica_model.dart';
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
import 'package:luma_app/widgets/mini_player.dart';

// De onde vem a lista de músicas
sealed class OrigemLista {
  const OrigemLista();
}

class OrigemAlbum extends OrigemLista {
  const OrigemAlbum(this.album);
  final AlbumDispositivoModel album;
}

class OrigemArtista extends OrigemLista {
  const OrigemArtista(this.nome);
  final String nome;
}

// Pasta de arquivos do aparelho
class OrigemDiretorio extends OrigemLista {
  const OrigemDiretorio(this.diretorio);
  final String diretorio;
}

// Playlist do usuário ou Favoritos
class OrigemPlaylist extends OrigemLista {
  const OrigemPlaylist(this.id);
  final String id;
}

void abrirListaMusicas(
  BuildContext context, {
  required OrigemLista origem,
  required MusicaService musicaService,
  required PastaService pastaService,
  required PlayerService playerService,
  required VoidCallback aoAbrirPlayer,
}) {
  Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => ListaMusicasScreen(
        origem: origem,
        musicaService: musicaService,
        pastaService: pastaService,
        playerService: playerService,
        aoAbrirPlayer: aoAbrirPlayer,
      ),
    ),
  );
}

// Lista de músicas de um álbum, artista, pasta do aparelho ou playlist
class ListaMusicasScreen extends StatefulWidget {
  const ListaMusicasScreen({
    super.key,
    required this.origem,
    required this.musicaService,
    required this.pastaService,
    required this.playerService,
    required this.aoAbrirPlayer,
  });

  final OrigemLista origem;
  final MusicaService musicaService;
  final PastaService pastaService;
  final PlayerService playerService;
  final VoidCallback aoAbrirPlayer;

  @override
  State<ListaMusicasScreen> createState() => _ListaMusicasScreenState();
}

class _ListaMusicasScreenState extends State<ListaMusicasScreen> {
  bool _carregando = true;

  String? get _playlistId => switch (widget.origem) {
    OrigemPlaylist(:final id) => id,
    _ => null,
  };

  @override
  void initState() {
    super.initState();
    widget.musicaService
        .buscarMusicas()
        .catchError((Object _) => <MusicaModel>[])
        .whenComplete(() {
          if (mounted) setState(() => _carregando = false);
        });
  }

  // Músicas visíveis agora, na ordem da tela
  List<MusicaModel> _musicasVisiveis() {
    final todas = widget.musicaService.musicas;
    return switch (widget.origem) {
      OrigemAlbum(:final album) => widget.musicaService.musicasDoAlbum(
        todas,
        album.id,
      ),
      OrigemArtista(:final nome) =>
        todas.where((m) => m.artista == nome).toList()..sort(_porAlbum),
      OrigemDiretorio(:final diretorio) =>
        todas.where((m) => diretorioDe(m.caminho) == diretorio).toList()
          ..sort((a, b) => a.caminho.compareTo(b.caminho)),
      OrigemPlaylist(:final id) => _daPlaylist(id),
    };
  }

  int _porAlbum(MusicaModel a, MusicaModel b) {
    final album = normalizarTexto(a.album).compareTo(normalizarTexto(b.album));
    return album != 0
        ? album
        : normalizarTexto(a.titulo).compareTo(normalizarTexto(b.titulo));
  }

  // Playlist usa todos os arquivos: desligar uma pasta em Pastas tira da
  // biblioteca, mas não apaga o que o usuário pôs na playlist
  List<MusicaModel> _daPlaylist(String id) {
    final pasta = widget.pastaService.pasta(id);
    if (pasta == null) return [];
    final resultado = resolverMusicas(
      pasta.musicas,
      widget.musicaService.arquivos,
    );
    // Ids mudaram no aparelho: salva os novos depois do build
    final mudou = [
      for (var i = 0; i < pasta.musicas.length; i++)
        pasta.musicas[i].id != resultado.refsAtualizadas[i].id,
    ].any((d) => d);
    if (mudou) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.pastaService.atualizarRefs(pasta.id, resultado.refsAtualizadas);
      });
    }
    return resultado.encontradas;
  }

  String get _titulo => switch (widget.origem) {
    OrigemAlbum(:final album) => album.nome,
    OrigemArtista(:final nome) => nome,
    OrigemDiretorio(:final diretorio) => nomeDoDiretorio(diretorio),
    OrigemPlaylist(:final id) => widget.pastaService.pasta(id)?.nome ?? '',
  };

  String get _tipo => switch (widget.origem) {
    OrigemAlbum(:final album) => album.artista,
    OrigemArtista() => 'Artista',
    OrigemDiretorio(:final diretorio) => caminhoCurto(diretorio),
    OrigemPlaylist() => 'Playlist',
  };

  Widget _buildCapa() {
    const lado = 88.0;
    return switch (widget.origem) {
      OrigemAlbum(:final album) => CapaWidget.album(album, tamanho: lado),
      OrigemArtista(:final nome) => CirculoArtista(nome: nome, tamanho: lado),
      OrigemDiretorio() => CapaIcone(
        tamanho: lado,
        icone: IconeLuma(Icone.pasta, tamanho: 36, cor: AppColors.destaque),
      ),
      OrigemPlaylist(:final id) => CapaIcone(
        tamanho: lado,
        icone: id == PastaService.idFavoritos
            ? const IconeLuma(
                Icone.coracao,
                tamanho: 36,
                cor: AppColors.primary,
                preenchimento: AppColors.primary,
              )
            : IconeLuma(Icone.fila, tamanho: 36, cor: AppColors.destaque),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.only(bottom: 12),
        child: MiniPlayer(
          playerService: widget.playerService,
          onAbrir: widget.aoAbrirPlayer,
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([
            widget.pastaService,
            widget.musicaService,
          ]),
          builder: (context, _) {
            final musicas = _carregando ? <MusicaModel>[] : _musicasVisiveis();
            return Column(
              children: [
                _buildTopBar(musicas),
                Expanded(
                  child: _carregando
                      ? const Center(child: CircularProgressIndicator())
                      : _buildLista(musicas),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // =========================
  // BARRA SUPERIOR
  // =========================
  Widget _buildTopBar(List<MusicaModel> musicas) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          BotaoIcone(
            icone: Icone.voltar,
            rotulo: 'Voltar',
            comFundo: true,
            onPressed: () => Navigator.maybePop(context),
          ),
          if (_playlistId == null && musicas.isNotEmpty)
            BotaoIcone(
              icone: Icone.listaMais,
              rotulo: 'Adicionar tudo à playlist',
              comFundo: true,
              onPressed: () =>
                  adicionarAPlaylist(context, widget.pastaService, musicas),
            ),
        ],
      ),
    );
  }

  Widget _buildCabecalho(List<MusicaModel> musicas) {
    final minutos = musicas.fold(0, (soma, m) => soma + m.duracao) / 60000;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
      child: Row(
        children: [
          _buildCapa(),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _titulo,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 24,
                    height: 1.12,
                    letterSpacing: -0.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _tipo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                Text(
                  '${contar(musicas.length, 'faixa')} · '
                  '${minutos.round()} min',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================
  // LISTA DE MÚSICAS
  // =========================
  Widget _buildLista(List<MusicaModel> musicas) {
    if (musicas.isEmpty) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: _buildCabecalho(musicas),
          ),
          Expanded(
            child: Aviso(
              icone: Icone.musica,
              texto: 'Nenhuma música ainda',
              detalhe: _playlistId == null
                  ? null
                  : 'Segure uma faixa da biblioteca para adicioná-la.',
            ),
          ),
        ],
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      itemCount: musicas.length + 2,
      itemBuilder: (context, posicao) {
        if (posicao == 0) return _buildCabecalho(musicas);
        if (posicao == 1) {
          return BotoesTocar(
            playerService: widget.playerService,
            musicas: musicas,
          );
        }
        final i = posicao - 2;
        return LinhaMusica(
          musica: musicas[i],
          playerService: widget.playerService,
          botaoMenu: true,
          onTap: () => widget.playerService.tocarFila(musicas, i),
          onMenu: () => abrirMenuMusica(
            context,
            musica: musicas[i],
            pastaService: widget.pastaService,
            playerService: widget.playerService,
            pastaId: _playlistId,
          ),
        );
      },
    );
  }
}
