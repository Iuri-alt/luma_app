import 'package:flutter/material.dart';
import 'package:luma_app/services/pasta_service.dart';
import 'package:luma_app/theme/app_colors.dart';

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
  final escolha = await showModalBottomSheet<String>(
    context: context,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            leading: Icon(Icons.add, color: AppColors.textSecondary),
            title: Text(
              'Nova playlist',
              style: TextStyle(color: AppColors.textPrimary),
            ),
            onTap: () => Navigator.pop(context, ''),
          ),
          for (final p in playlists)
            ListTile(
              leading: Icon(Icons.queue_music, color: AppColors.textSecondary),
              title: Text(p.nome, style: TextStyle(color: AppColors.textPrimary)),
              onTap: () => Navigator.pop(context, p.id),
            ),
        ],
      ),
    ),
  );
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
      backgroundColor: AppColors.surface,
      title: Text(
        widget.titulo,
        style: TextStyle(color: AppColors.textPrimary),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        style: TextStyle(color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: 'Nome da playlist',
          hintStyle: TextStyle(color: AppColors.textSecondary),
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
              color: valido ? AppColors.primary : AppColors.gray,
            ),
          ),
        ),
      ],
    );
  }
}
