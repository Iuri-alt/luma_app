import 'package:material_ui/material_ui.dart';
import 'package:luma_app/functions/luma_functions.dart';
import 'package:luma_app/models/musica_model.dart';
import 'package:luma_app/services/player_service.dart';
import 'package:luma_app/theme/app_colors.dart';
import 'package:luma_app/widgets/botoes.dart';
import 'package:luma_app/widgets/capa_widget.dart';
import 'package:luma_app/widgets/icone_luma.dart';
import 'package:luma_app/widgets/linha_musica.dart';

class TituloTela extends StatelessWidget {
  const TituloTela(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        texto,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 28,
          letterSpacing: -0.84,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

// "Tocar tudo" e "Aleatório" em cima das listas
class BotoesTocar extends StatelessWidget {
  const BotoesTocar({
    super.key,
    required this.playerService,
    required this.musicas,
  });

  final PlayerService playerService;
  final List<MusicaModel> musicas;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          BotaoPilula(
            icone: Icone.tocar,
            texto: 'Tocar tudo',
            principal: true,
            onPressed: () => playerService.tocarTudo(musicas),
          ),
          BotaoPilula(
            icone: Icone.aleatorio,
            texto: 'Aleatório',
            onPressed: () => playerService.tocarEmbaralhado(musicas),
          ),
        ],
      ),
    );
  }
}

class LinhaArtista extends StatelessWidget {
  const LinhaArtista({
    super.key,
    required this.nome,
    required this.quantidade,
    required this.onTap,
  });

  final String nome;
  final int quantidade;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            CirculoArtista(nome: nome),
            const SizedBox(width: 14),
            Expanded(
              child: TextosLinha(
                titulo: nome,
                detalhe: 'Artista · ${contar(quantidade, 'faixa')}',
              ),
            ),
            const SizedBox(width: 8),
            IconeLuma(Icone.direita, tamanho: 18, cor: AppColors.apagado),
          ],
        ),
      ),
    );
  }
}

class CirculoArtista extends StatelessWidget {
  const CirculoArtista({super.key, required this.nome, this.tamanho = 56});

  final String nome;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    final estilo = EstiloCapa.doNome(nome);
    return ExcludeSemantics(
      child: Container(
        width: tamanho,
        height: tamanho,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: estilo.gradiente,
          shape: BoxShape.circle,
        ),
        child: Text(
          siglaDe(nome).characters.first,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            color: estilo.frente,
            fontSize: tamanho * 0.39,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

// Cartão de pasta do aparelho ou playlist
class CartaoBiblioteca extends StatelessWidget {
  const CartaoBiblioteca({
    super.key,
    required this.icone,
    required this.titulo,
    required this.detalhe,
    required this.onTap,
    this.lateral,
    this.onMenu,
  });

  final Widget icone;
  final String titulo;
  final String detalhe;
  final VoidCallback onTap;
  final String? lateral;
  final VoidCallback? onMenu;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onMenu,
        child: Padding(
          padding: EdgeInsets.fromLTRB(12, 12, onMenu == null ? 12 : 4, 12),
          child: Row(
            children: [
              CapaIcone(icone: icone, tamanho: 40),
              const SizedBox(width: 12),
              Expanded(
                child: TextosLinha(
                  titulo: titulo,
                  detalhe: detalhe,
                  tamanhoDetalhe: 12,
                ),
              ),
              if (lateral != null) ...[
                const SizedBox(width: 12),
                Text(
                  lateral!,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
              if (onMenu != null)
                BotaoIcone(
                  icone: Icone.mais,
                  rotulo: 'Opções de $titulo',
                  tamanhoIcone: 20,
                  cor: AppColors.apagado,
                  onPressed: onMenu,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
