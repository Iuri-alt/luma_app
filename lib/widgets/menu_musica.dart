import 'package:material_ui/material_ui.dart';
import 'package:luma_app/models/musica_model.dart';
import 'package:luma_app/services/pasta_service.dart';
import 'package:luma_app/services/player_service.dart';
import 'package:luma_app/widgets/dialogo_nome_playlist.dart';
import 'package:luma_app/widgets/folha_opcoes.dart';
import 'package:luma_app/widgets/icone_luma.dart';

enum _Acao { emSeguida, fila, playlist, favoritar, remover }

// Menu de uma música. pastaId: playlist em que ela está sendo mostrada.
Future<void> abrirMenuMusica(
  BuildContext context, {
  required MusicaModel musica,
  required PastaService pastaService,
  required PlayerService playerService,
  String? pastaId,
}) async {
  final favorito = pastaService.ehFavorito(musica.id);
  final escolha = await mostrarOpcoes(context, titulo: musica.titulo, [
    const Opcao(_Acao.emSeguida, Icone.proxima, 'Tocar em seguida'),
    const Opcao(_Acao.fila, Icone.fila, 'Adicionar à fila'),
    const Opcao(_Acao.playlist, Icone.listaMais, 'Adicionar à playlist'),
    Opcao(
      _Acao.favoritar,
      Icone.coracao,
      favorito ? 'Desfavoritar' : 'Favoritar',
      marcada: favorito,
    ),
    if (pastaId != null)
      const Opcao(_Acao.remover, Icone.remover, 'Remover da playlist'),
  ]);
  if (escolha == null || !context.mounted) return;

  switch (escolha) {
    case _Acao.emSeguida:
      await playerService.tocarEmSeguida(musica);
    case _Acao.fila:
      await playerService.adicionarAFila(musica);
    case _Acao.playlist:
      await adicionarAPlaylist(context, pastaService, [
        musica,
      ], excluirId: pastaId);
    case _Acao.favoritar:
      await pastaService.alternarFavorito(musica);
    case _Acao.remover:
      await pastaService.removerMusica(pastaId!, musica.id);
  }
}

// Pergunta a playlist e adiciona as músicas nela
Future<void> adicionarAPlaylist(
  BuildContext context,
  PastaService pastaService,
  List<MusicaModel> musicas, {
  String? excluirId,
}) async {
  final pastaId = await escolherPlaylist(
    context,
    pastaService,
    excluirId: excluirId,
  );
  if (pastaId != null) await pastaService.adicionarMusicas(pastaId, musicas);
}
