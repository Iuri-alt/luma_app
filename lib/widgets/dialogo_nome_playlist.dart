import 'package:material_ui/material_ui.dart';
import 'package:luma_app/services/pasta_service.dart';
import 'package:luma_app/theme/app_colors.dart';
import 'package:luma_app/widgets/folha_opcoes.dart';
import 'package:luma_app/widgets/icone_luma.dart';

// Mostra as playlists existentes + "Nova playlist" e devolve o id escolhido
// (cria a playlist se for o caso). Devolve null se cancelar.
Future<String?> escolherPlaylist(
  BuildContext context,
  PastaService pastaService, {
  String? excluirId,
}) async {
  final playlists = pastaService.playlists
      .where((p) => p.id != excluirId)
      .toList();
  final escolha = await mostrarOpcoes(context, [
    const Opcao('', Icone.adicionar, 'Nova playlist'),
    for (final p in playlists) Opcao(p.id, Icone.fila, p.nome),
  ], titulo: 'Adicionar à playlist');
  if (escolha == null || !context.mounted) return null;
  if (escolha.isNotEmpty) return escolha;
  final nome = await pedirNomePlaylist(context);
  if (nome == null) return null;
  return (await pastaService.criar(nome)).id;
}

// Pede o nome de uma playlist. Devolve null se cancelar.
// O botão de confirmar fica desabilitado enquanto o nome estiver vazio.
Future<String?> pedirNomePlaylist(
  BuildContext context, {
  String titulo = 'Nova playlist',
  String acao = 'Criar',
  String inicial = '',
}) {
  return showDialog<String>(
    context: context,
    builder: (context) =>
        _DialogoNomePlaylist(titulo: titulo, acao: acao, inicial: inicial),
  );
}

class _DialogoNomePlaylist extends StatefulWidget {
  const _DialogoNomePlaylist({
    required this.titulo,
    required this.acao,
    required this.inicial,
  });

  final String titulo;
  final String acao;
  final String inicial;

  @override
  State<_DialogoNomePlaylist> createState() => _DialogoNomePlaylistState();
}

class _DialogoNomePlaylistState extends State<_DialogoNomePlaylist> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.inicial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirmar() {
    final nome = _controller.text.trim();
    if (nome.isNotEmpty) Navigator.pop(context, nome);
  }

  @override
  Widget build(BuildContext context) {
    final valido = _controller.text.trim().isNotEmpty;
    return AlertDialog(
      title: Text(widget.titulo),
      content: TextField(
        controller: _controller,
        autofocus: true,
        style: TextStyle(color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: 'Nome da playlist',
          hintStyle: TextStyle(color: AppColors.textSecondary),
          filled: true,
          fillColor: AppColors.veu(0.06),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _confirmar(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Cancelar',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
        TextButton(
          onPressed: valido ? _confirmar : null,
          child: Text(
            widget.acao,
            style: TextStyle(
              color: valido ? AppColors.destaque : AppColors.apagado,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
