import 'package:material_ui/material_ui.dart';
import 'package:luma_app/theme/app_colors.dart';
import 'package:luma_app/widgets/icone_luma.dart';

// Botão redondo só com ícone
class BotaoIcone extends StatelessWidget {
  const BotaoIcone({
    super.key,
    required this.icone,
    required this.rotulo,
    required this.onPressed,
    this.lado = 40,
    this.tamanhoIcone = 22,
    this.cor,
    this.preenchimento,
    this.comFundo = false,
    this.selo,
  });

  final Icone icone;
  // Lido pelo leitor de tela e mostrado ao segurar
  final String rotulo;
  final VoidCallback? onPressed;
  final double lado;
  final double tamanhoIcone;
  final Color? cor;
  final Color? preenchimento;
  final bool comFundo;
  // Bolinha no canto ("1" do repetir faixa)
  final String? selo;

  @override
  Widget build(BuildContext context) {
    final selo = this.selo;
    return Tooltip(
      message: rotulo,
      child: Semantics(
        button: true,
        child: Material(
          color: comFundo ? AppColors.veu(0.08) : Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox.square(
              dimension: lado,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  IconeLuma(
                    icone,
                    tamanho: tamanhoIcone,
                    cor: cor ?? AppColors.textPrimary,
                    preenchimento: preenchimento,
                  ),
                  if (selo != null)
                    Positioned(
                      top: 5,
                      right: 4,
                      child: Container(
                        width: 14,
                        height: 14,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          selo,
                          textScaler: TextScaler.noScaling,
                          style: const TextStyle(
                            color: AppColors.sobrePrimary,
                            fontSize: 9,
                            height: 1,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Botão de tocar/pausar em círculo laranja. Encolhe um pouco ao apertar.
class BotaoTocar extends StatefulWidget {
  const BotaoTocar({
    super.key,
    required this.tocando,
    required this.onPressed,
    this.lado = 80,
    this.tamanhoIcone = 32,
    this.comSombra = false,
  });

  final bool tocando;
  final VoidCallback onPressed;
  final double lado;
  final double tamanhoIcone;
  final bool comSombra;

  @override
  State<BotaoTocar> createState() => _BotaoTocarState();
}

class _BotaoTocarState extends State<BotaoTocar> {
  bool _apertado = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tocando ? 'Pausar' : 'Tocar',
      child: Semantics(
        button: true,
        child: GestureDetector(
          onTap: widget.onPressed,
          onTapDown: (_) => setState(() => _apertado = true),
          onTapUp: (_) => setState(() => _apertado = false),
          onTapCancel: () => setState(() => _apertado = false),
          child: AnimatedScale(
            scale: _apertado ? 0.96 : 1,
            duration: const Duration(milliseconds: 100),
            child: Container(
              width: widget.lado,
              height: widget.lado,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                boxShadow: widget.comSombra
                    ? [
                        BoxShadow(
                          color: AppColors.tinta(0.6),
                          offset: const Offset(0, 12),
                          blurRadius: 32,
                          spreadRadius: -6,
                        ),
                      ]
                    : null,
              ),
              // O triângulo parece torto se ficar no centro exato
              child: Padding(
                padding: EdgeInsets.only(
                  left: widget.tocando ? 0 : widget.tamanhoIcone / 10,
                ),
                child: IconeLuma(
                  widget.tocando ? Icone.pausar : Icone.tocar,
                  tamanho: widget.tamanhoIcone,
                  cor: AppColors.sobrePrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Botão arredondado com texto e ícone opcional
class BotaoPilula extends StatelessWidget {
  const BotaoPilula({
    super.key,
    required this.texto,
    required this.onPressed,
    this.icone,
    this.principal = false,
    this.compacto = false,
  });

  final String texto;
  final VoidCallback? onPressed;
  final Icone? icone;
  final bool principal;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final cor = principal ? AppColors.sobrePrimary : AppColors.textPrimary;
    final icone = this.icone;
    return Semantics(
      button: true,
      child: Material(
        color: principal ? AppColors.primary : AppColors.veu(0.08),
        borderRadius: BorderRadius.circular(999),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Container(
            constraints: BoxConstraints(minHeight: compacto ? 34 : 40),
            padding: EdgeInsets.fromLTRB(
              compacto || icone != null ? 14 : 18,
              4,
              compacto ? 14 : 18,
              4,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icone != null) ...[
                  IconeLuma(icone, tamanho: 16, cor: cor),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    texto,
                    style: TextStyle(
                      color: cor,
                      fontSize: compacto ? 13 : 14,
                      fontWeight: compacto ? FontWeight.w600 : FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Etiqueta que liga e desliga (abas, formatos, predefinições do EQ)
class Etiqueta extends StatelessWidget {
  const Etiqueta({
    super.key,
    required this.texto,
    required this.ligada,
    required this.onTap,
    this.alaranjada = false,
  });

  final String texto;
  final bool ligada;
  final VoidCallback? onTap;
  // true: fundo laranja transparente; false: invertida (abas)
  final bool alaranjada;

  @override
  Widget build(BuildContext context) {
    final (fundo, letra, borda) = switch ((alaranjada, ligada)) {
      (true, true) => (
        AppColors.tinta(0.16),
        AppColors.destaque,
        AppColors.tinta(0.4),
      ),
      (true, false) => (
        Colors.transparent,
        AppColors.textSecondary,
        AppColors.contorno,
      ),
      (false, true) => (
        AppColors.textPrimary,
        AppColors.background,
        AppColors.textPrimary,
      ),
      (false, false) => (
        Colors.transparent,
        AppColors.textPrimary,
        AppColors.contorno,
      ),
    };
    return Semantics(
      button: true,
      selected: ligada,
      child: Material(
        color: fundo,
        shape: StadiumBorder(side: BorderSide(color: borda)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: BoxConstraints(minHeight: alaranjada ? 32 : 34),
            padding: EdgeInsets.symmetric(horizontal: alaranjada ? 12 : 14),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                texto,
                style: TextStyle(
                  color: letra,
                  fontSize: alaranjada ? 12 : 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Interruptor do protótipo: trilho de 48x28 com bolinha de 22
class InterruptorLuma extends StatelessWidget {
  const InterruptorLuma({
    super.key,
    required this.ligado,
    required this.onChanged,
    required this.rotulo,
  });

  final bool ligado;
  final ValueChanged<bool> onChanged;
  final String rotulo;

  @override
  Widget build(BuildContext context) {
    const duracao = Duration(milliseconds: 200);
    return Semantics(
      label: rotulo,
      toggled: ligado,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!ligado),
        child: AnimatedContainer(
          duration: duracao,
          width: 48,
          height: 28,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: ligado ? AppColors.primary : AppColors.contorno,
            borderRadius: BorderRadius.circular(14),
          ),
          child: AnimatedAlign(
            duration: duracao,
            alignment: ligado ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 22,
              height: 22,
              decoration: const BoxDecoration(
                color: AppColors.claro,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x66000000),
                    offset: Offset(0, 1),
                    blurRadius: 3,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
