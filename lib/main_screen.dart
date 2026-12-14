import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:luma_app/biblioteca_screen.dart';
import 'package:luma_app/buscar_screen.dart';
import 'package:luma_app/config_screen.dart';
import 'package:luma_app/fila_screen.dart';
import 'package:luma_app/pastas_screen.dart';
import 'package:luma_app/reproducao_screen.dart';
import 'package:luma_app/services/configuracoes_service.dart';
import 'package:luma_app/services/equalizador_service.dart';
import 'package:luma_app/services/musica_service.dart';
import 'package:luma_app/services/pasta_service.dart';
import 'package:luma_app/services/player_service.dart';
import 'package:luma_app/theme/app_colors.dart';
import 'package:luma_app/widgets/barra_navegacao.dart';
import 'package:luma_app/widgets/mini_player.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({
    super.key,
    required this.musicaService,
    required this.pastaService,
    required this.playerService,
    required this.configuracoesService,
    required this.equalizadorService,
  });

  final MusicaService musicaService;
  final PastaService pastaService;
  final PlayerService playerService;
  final ConfiguracoesService configuracoesService;
  final EqualizadorService equalizadorService;

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _aba = BarraNavegacao.biblioteca;
  final _focoBusca = FocusNode();
  final _pastas = GlobalKey<PastasScreenState>();
  StreamSubscription<String>? _erros;

  @override
  void initState() {
    super.initState();
    // Aqui e não na tela de reprodução: a música pode falhar com ela fechada
    _erros = widget.playerService.erros.listen((mensagem) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mensagem)));
    });
  }

  @override
  void dispose() {
    _erros?.cancel();
    _focoBusca.dispose();
    super.dispose();
  }

  // =========================
  // NAVEGAÇÃO
  // =========================
  void _irPara(int aba) {
    if (aba == BarraNavegacao.fila) {
      _abrirFila();
      return;
    }
    _focoBusca.unfocus();
    setState(() => _aba = aba);
  }

  void _abrirBusca() {
    _irPara(BarraNavegacao.buscar);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _focoBusca.requestFocus(),
    );
  }

  void _abrirPlayer() {
    Navigator.push(
      context,
      _rotaDeBaixo(
        ReproducaoScreen(
          playerService: widget.playerService,
          pastaService: widget.pastaService,
          equalizadorService: widget.equalizadorService,
          dispositivoService: widget.musicaService.dispositivo,
          aoAbrirFila: _abrirFila,
        ),
      ),
    );
  }

  void _abrirFila() {
    Navigator.push(
      context,
      _rotaDeBaixo(FilaScreen(playerService: widget.playerService)),
    );
  }

  void _abrirConfig() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ConfigScreen(
          configuracoesService: widget.configuracoesService,
          musicaService: widget.musicaService,
          equalizadorService: widget.equalizadorService,
        ),
      ),
    );
  }

  // Botão voltar do Android: sobe uma pasta, depois volta para a Biblioteca
  void _voltar() {
    if (_aba == BarraNavegacao.pastas &&
        (_pastas.currentState?.subir() ?? false)) {
      return;
    }
    _irPara(BarraNavegacao.biblioteca);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _aba == BarraNavegacao.biblioteca,
      onPopInvokedWithResult: (saiu, _) {
        if (!saiu) _voltar();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: IndexedStack(
          index: switch (_aba) {
            BarraNavegacao.buscar => 1,
            BarraNavegacao.pastas => 2,
            _ => 0,
          },
          children: [
            BibliotecaScreen(
              musicaService: widget.musicaService,
              pastaService: widget.pastaService,
              playerService: widget.playerService,
              configuracoesService: widget.configuracoesService,
              aoAbrirPlayer: _abrirPlayer,
              aoAbrirBusca: _abrirBusca,
              aoAbrirConfig: _abrirConfig,
            ),
            BuscarScreen(
              musicaService: widget.musicaService,
              pastaService: widget.pastaService,
              playerService: widget.playerService,
              foco: _focoBusca,
              aoAbrirPlayer: _abrirPlayer,
            ),
            PastasScreen(
              key: _pastas,
              musicaService: widget.musicaService,
              configuracoesService: widget.configuracoesService,
            ),
          ],
        ),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Em Pastas o lugar é do botão de escanear
            if (_aba != BarraNavegacao.pastas)
              MiniPlayer(
                playerService: widget.playerService,
                onAbrir: _abrirPlayer,
              ),
            BarraNavegacao(atual: _aba, onTap: _irPara),
          ],
        ),
      ),
    );
  }
}

// Tela que sobe de baixo, como a seta para baixo do cabeçalho sugere
Route<void> _rotaDeBaixo(Widget tela) => PageRouteBuilder<void>(
  pageBuilder: (_, _, _) => tela,
  transitionDuration: const Duration(milliseconds: 320),
  reverseTransitionDuration: const Duration(milliseconds: 240),
  transitionsBuilder: (_, animacao, _, filho) => SlideTransition(
    position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(
      CurvedAnimation(
        parent: animacao,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
    ),
    child: filho,
  ),
);
