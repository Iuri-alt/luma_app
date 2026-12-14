import 'package:material_ui/material_ui.dart';

// Ícones do app: traços de 2px em uma grade 24x24, com pontas redondas.
// Desenhados a partir dos mesmos caminhos SVG do protótipo.
enum Icone {
  anterior('M19 20 9 12 19 4Z M5 19V5', cheio: true),
  proxima('M5 4 15 12 5 20Z M19 5V19', cheio: true),
  tocar('M6 3 20 12 6 21Z', cheio: true),
  pausar(
    'M6.5 4h2a1.5 1.5 0 0 1 1.5 1.5v13a1.5 1.5 0 0 1 -1.5 1.5h-2'
    'a1.5 1.5 0 0 1 -1.5 -1.5v-13a1.5 1.5 0 0 1 1.5 -1.5Z'
    'M15.5 4h2a1.5 1.5 0 0 1 1.5 1.5v13a1.5 1.5 0 0 1 -1.5 1.5h-2'
    'a1.5 1.5 0 0 1 -1.5 -1.5v-13a1.5 1.5 0 0 1 1.5 -1.5Z',
    cheio: true,
    traco: 0,
  ),
  aleatorio(
    'm18 14 4 4-4 4 M18 2l4 4-4 4'
    'M2 18h1.973a4 4 0 0 0 3.3-1.7l5.454-8.6a4 4 0 0 1 3.3-1.7H22'
    'M2 6h1.972a4 4 0 0 1 3.6 2.2'
    'M22 18h-6.041a4 4 0 0 1-3.3-1.8l-.359-.45',
  ),
  repetir(
    'm17 2 4 4-4 4 M3 11v-1a4 4 0 0 1 4-4h14'
    'M7 22l-4-4 4-4 M21 13v1a4 4 0 0 1-4 4H3',
  ),
  coracao(
    'M19 14c1.49-1.46 3-3.21 3-5.5A5.5 5.5 0 0 0 16.5 3c-1.76 0-3 .5-4.5 2'
    '-1.5-1.5-2.74-2-4.5-2A5.5 5.5 0 0 0 2 8.5c0 2.3 1.5 4.05 3 5.5l7 7Z',
  ),
  fila(
    'M21 15V6 M18.5 18a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5Z'
    'M12 12H3 M16 6H3 M12 18H3',
  ),
  aparelho(
    'M7 2h10a3 3 0 0 1 3 3v14a3 3 0 0 1 -3 3h-10a3 3 0 0 1 -3 -3v-14'
    'a3 3 0 0 1 3 -3Z M8 14a4 4 0 1 0 8 0a4 4 0 1 0 -8 0Z M12 6h.01',
  ),
  baixo('m6 9 6 6 6-6'),
  direita('m9 18 6-6-6-6'),
  voltar('m12 19-7-7 7-7 M19 12H5'),
  mais('M5 12h.01M12 12h.01M19 12h.01', traco: 2.6),
  buscar('M3 11a8 8 0 1 0 16 0a8 8 0 1 0 -16 0Z M21 21l-4.3-4.3'),
  adicionar('M5 12h14M12 5v14'),
  ordenar('m21 16-4 4-4-4 M17 20V4 M3 8l4-4 4 4 M7 4v16'),
  biblioteca('m16 6 4 14 M12 6v14 M8 8v12 M4 4v16'),
  pasta(
    'M20 20a2 2 0 0 0 2-2V8a2 2 0 0 0-2-2h-7.9a2 2 0 0 1-1.69-.9L9.6 3.9'
    'A2 2 0 0 0 7.93 3H4a2 2 0 0 0-2 2v13a2 2 0 0 0 2 2Z',
  ),
  remover('M3 12a9 9 0 1 0 18 0a9 9 0 1 0 -18 0Z M8 12h8'),
  arrastar('M4 9h16M4 15h16'),
  check('M20 6 9 17l-5-5', traco: 3.5),
  atualizar(
    'M3 12a9 9 0 0 1 9-9 9.75 9.75 0 0 1 6.74 2.74L21 8 M21 3v5h-5'
    'M21 12a9 9 0 0 1-9 9 9.75 9.75 0 0 1-6.74-2.74L3 16 M8 16H3v5',
    traco: 2.2,
  ),
  // Fora do protótipo, no mesmo traço
  equalizador(
    'M4 21v-7 M4 10V3 M12 21v-9 M12 8V3 M20 21v-5 M20 12V3'
    'M2 14h4 M10 8h4 M18 16h4',
  ),
  listaMais('M11 12H3 M16 6H3 M16 18H3 M18 9v6 M21 12h-6'),
  editar('M17 3a2.85 2.83 0 1 1 4 4L7.5 20.5 2 22l1.5-5.5Z M15 5l4 4'),
  excluir(
    'M3 6h18 M19 6v14c0 1-1 2-2 2H7c-1 0-2-1-2-2V6'
    'M8 6V4c0-1 1-2 2-2h4c1 0 2 1 2 2v2',
  ),
  alerta('M2 12a10 10 0 1 0 20 0a10 10 0 1 0 -20 0Z M12 8v4 M12 16h.01'),
  musica(
    'M9 18V5l12-2v13 M3 18a3 3 0 1 0 6 0a3 3 0 1 0 -6 0Z'
    'M15 16a3 3 0 1 0 6 0a3 3 0 1 0 -6 0Z',
  ),
  fechar('M18 6 6 18 M6 6l12 12'),
  lua('M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z'),
  disco(
    'M22 12H2 M5.45 5.11 2 12v6a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2v-6'
    'l-3.45-6.89A2 2 0 0 0 16.76 4H7.24a2 2 0 0 0-1.79 1.11Z'
    'M6 16h.01 M10 16h.01',
  );

  const Icone(this.caminho, {this.cheio = false, this.traco = 2});

  final String caminho;
  // Preenchido com a própria cor, além do traço
  final bool cheio;
  final double traco;
}

class IconeLuma extends StatelessWidget {
  const IconeLuma(
    this.icone, {
    super.key,
    this.tamanho = 22,
    required this.cor,
    this.preenchimento,
  });

  final Icone icone;
  final double tamanho;
  final Color cor;
  // Cor de dentro, para ícones de contorno (coração favoritado, pasta)
  final Color? preenchimento;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(tamanho),
      painter: _PintorIcone(icone, cor, preenchimento),
    );
  }
}

class _PintorIcone extends CustomPainter {
  _PintorIcone(this.icone, this.cor, this.preenchimento);

  final Icone icone;
  final Color cor;
  final Color? preenchimento;

  static final Map<Icone, Path> _prontos = {};

  @override
  void paint(Canvas canvas, Size size) {
    final path = _prontos[icone] ??= lerCaminhoSvg(icone.caminho);
    canvas.scale(size.width / 24);
    final dentro = preenchimento ?? (icone.cheio ? cor : null);
    if (dentro != null) canvas.drawPath(path, Paint()..color = dentro);
    if (icone.traco == 0) return;
    canvas.drawPath(
      path,
      Paint()
        ..color = cor
        ..style = PaintingStyle.stroke
        ..strokeWidth = icone.traco
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_PintorIcone antigo) =>
      antigo.icone != icone ||
      antigo.cor != cor ||
      antigo.preenchimento != preenchimento;
}

final _pedacosSvg = RegExp(r'[a-zA-Z]|-?(?:\d+\.?\d*|\.\d+)');

// Lê o "d" de um <path> SVG. Cobre só os comandos usados nos ícones acima:
// M L H V C A Z, absolutos e relativos.
Path lerCaminhoSvg(String d) {
  final pedacos = [for (final m in _pedacosSvg.allMatches(d)) m[0]!];
  final path = Path();
  var i = 0;
  var comando = '';
  var atual = Offset.zero;
  var inicio = Offset.zero;

  double numero() => double.parse(pedacos[i++]);
  Offset ponto(Offset base) {
    final x = numero();
    return base + Offset(x, numero());
  }

  while (i < pedacos.length) {
    if (RegExp('[a-zA-Z]').hasMatch(pedacos[i])) comando = pedacos[i++];
    final relativo = comando == comando.toLowerCase();
    final base = relativo ? atual : Offset.zero;
    switch (comando.toUpperCase()) {
      case 'M':
        atual = inicio = ponto(base);
        path.moveTo(atual.dx, atual.dy);
        // Pares seguintes ao M são linhas
        comando = relativo ? 'l' : 'L';
      case 'L':
        atual = ponto(base);
        path.lineTo(atual.dx, atual.dy);
      case 'H':
        atual = Offset(base.dx + numero(), atual.dy);
        path.lineTo(atual.dx, atual.dy);
      case 'V':
        atual = Offset(atual.dx, base.dy + numero());
        path.lineTo(atual.dx, atual.dy);
      case 'C':
        final a = ponto(base);
        final b = ponto(base);
        atual = ponto(base);
        path.cubicTo(a.dx, a.dy, b.dx, b.dy, atual.dx, atual.dy);
      case 'A':
        final raio = Radius.elliptical(numero(), numero());
        final rotacao = numero();
        final grande = numero() == 1;
        final horario = numero() == 1;
        atual = ponto(base);
        path.arcToPoint(
          atual,
          radius: raio,
          rotation: rotacao,
          largeArc: grande,
          clockwise: horario,
        );
      case 'Z':
        path.close();
        atual = inicio;
      default:
        throw FormatException('Comando SVG não suportado: $comando');
    }
  }
  return path;
}
