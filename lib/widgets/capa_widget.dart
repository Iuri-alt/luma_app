import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:luma_app/functions/luma_functions.dart';
import 'package:luma_app/models/album_dispositivo_model.dart';
import 'package:luma_app/models/musica_model.dart';
import 'package:luma_app/services/dispositivo_service.dart';
import 'package:luma_app/theme/app_colors.dart';

// Cores da capa de quem não tem imagem no arquivo
class EstiloCapa {
  const EstiloCapa(this.inicio, this.fim, this.frente, this.brilho);

  final Color inicio;
  final Color fim;
  final Color frente;
  // Luz atrás da capa nas telas Reprodução e Fila
  final Color brilho;

  // linear-gradient(150deg, ...) do protótipo
  LinearGradient get gradiente => LinearGradient(
    begin: const Alignment(-0.58, -1),
    end: const Alignment(0.58, 1),
    colors: [inicio, fim],
  );

  static const _todos = [
    EstiloCapa(
      Color(0xFFFF563C),
      Color(0xFFAE1800),
      Color(0xFFFFF2EF),
      Color(0x61FF563C),
    ),
    EstiloCapa(
      Color(0xFF2D2B2B),
      Color(0xFF121113),
      Color(0xFFFF563C),
      Color(0x38A09696),
    ),
    EstiloCapa(
      Color(0xFFF8F4F4),
      Color(0xFFBAB6B6),
      Color(0xFF201E1D),
      Color(0x42DCD7D7),
    ),
    EstiloCapa(
      Color(0xFFFFC4B8),
      Color(0xFFFF9783),
      Color(0xFF4D170E),
      Color(0x52FF9783),
    ),
    EstiloCapa(
      Color(0xFF7C1405),
      Color(0xFF2D0D08),
      Color(0xFFFFC4B8),
      Color(0x66AE1800),
    ),
    EstiloCapa(
      Color(0xFF605D5D),
      Color(0xFF2D2B2B),
      Color(0xFFFF9783),
      Color(0x4D7D7979),
    ),
  ];

  // O mesmo álbum sempre cai na mesma cor
  static EstiloCapa de(int chave) => _todos[chave.abs() % _todos.length];
  static EstiloCapa daMusica(MusicaModel m) => de(m.albumId ?? m.id);
  // hashCode de String pode mudar entre versões do Dart; a soma não muda
  static EstiloCapa doNome(String nome) =>
      de(nome.runes.fold(0, (soma, letra) => soma + letra));
}

// Imagens já lidas do aparelho, as mais usadas por último
class _CacheCapas {
  static const _limite = 120;
  // Map do Dart guarda a ordem de entrada: a primeira chave é a mais antiga
  static final _itens = <String, Future<Uint8List?>>{};

  static Future<Uint8List?> ler(int id, int tamanho, {bool deAlbum = false}) {
    final chave = '$deAlbum-$id-$tamanho';
    final pronta =
        _itens.remove(chave) ??
        const DispositivoService().capa(id, deAlbum: deAlbum, tamanho: tamanho);
    _itens[chave] = pronta;
    if (_itens.length > _limite) _itens.remove(_itens.keys.first);
    return pronta;
  }
}

// Capa do arquivo ou, sem ela, gradiente com as iniciais do álbum
class CapaWidget extends StatefulWidget {
  CapaWidget.musica(
    MusicaModel musica, {
    super.key,
    this.tamanho = 48,
    this.raio = 8,
    this.rotulos = false,
    this.ano,
  }) : id = musica.id,
       deAlbum = false,
       nome = musica.album,
       estilo = EstiloCapa.daMusica(musica);

  CapaWidget.album(
    AlbumDispositivoModel album, {
    super.key,
    this.tamanho = 48,
    this.raio = 14,
    this.rotulos = false,
  }) : id = album.id,
       deAlbum = true,
       nome = album.nome,
       ano = null,
       estilo = EstiloCapa.de(album.id);

  final int id;
  // id é de álbum, não de música
  final bool deAlbum;
  final String nome;
  final EstiloCapa estilo;
  final double tamanho;
  final double raio;
  // Nome do álbum (e ano) no topo da capa sem imagem
  final bool rotulos;
  final String? ano;

  @override
  State<CapaWidget> createState() => _CapaWidgetState();
}

class _CapaWidgetState extends State<CapaWidget> {
  Uint8List? _imagem;
  int? _tamanhoLido;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ler();
  }

  @override
  void didUpdateWidget(CapaWidget antigo) {
    super.didUpdateWidget(antigo);
    if (antigo.id != widget.id || antigo.deAlbum != widget.deAlbum) {
      _tamanhoLido = null;
      _imagem = null;
    }
    _ler();
  }

  Future<void> _ler() async {
    // Pede a imagem no tamanho físico real da tela (considerando a densidade
    // de pixels do aparelho), senão ela vem pequena e sai borrada ao esticar
    final densidade = MediaQuery.devicePixelRatioOf(context);
    final tamanho = (widget.tamanho * densidade).round().clamp(100, 1000);
    if (tamanho == _tamanhoLido) return;
    _tamanhoLido = tamanho;
    final id = widget.id;
    final imagem = await _CacheCapas.ler(id, tamanho, deAlbum: widget.deAlbum);
    if (mounted && id == widget.id && imagem != null) {
      setState(() => _imagem = imagem);
    }
  }

  @override
  Widget build(BuildContext context) {
    final imagem = _imagem;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.raio),
        child: SizedBox.square(
          dimension: widget.tamanho,
          child: imagem == null
              ? _buildSemImagem()
              : Image.memory(
                  imagem,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (_, _, _) => _buildSemImagem(),
                ),
        ),
      ),
    );
  }

  Widget _buildSemImagem() {
    final lado = widget.tamanho;
    final grande = lado > 250;
    final cor = widget.estilo.frente;
    final topo = TextStyle(
      color: cor,
      fontSize: grande ? 11 : 9,
      letterSpacing: grande ? 1.54 : 1.26,
      fontWeight: FontWeight.w600,
    );
    return DecoratedBox(
      decoration: BoxDecoration(gradient: widget.estilo.gradiente),
      child: Stack(
        children: [
          if (widget.rotulos)
            Positioned(
              top: grande ? 20 : 12,
              left: grande ? 22 : 12,
              right: grande ? 22 : 12,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.nome.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textScaler: TextScaler.noScaling,
                      style: topo,
                    ),
                  ),
                  if (widget.ano != null)
                    Text(
                      widget.ano!,
                      textScaler: TextScaler.noScaling,
                      style: topo,
                    ),
                ],
              ),
            ),
          Positioned(
            left: (lado * 0.1).clamp(4, 16),
            bottom: (lado * -0.07).clamp(-18, -3),
            child: Text(
              siglaDe(widget.nome),
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                color: cor,
                fontSize: lado / 2,
                height: 1,
                letterSpacing: lado / 2 * -0.055,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Quadrado com ícone, para playlists e favoritos
class CapaIcone extends StatelessWidget {
  const CapaIcone({super.key, required this.icone, this.tamanho = 48});

  final Widget icone;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamanho,
      height: tamanho,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.tinta(0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: icone,
    );
  }
}

// Luz da cor da capa atrás do topo da tela. Muda devagar entre as músicas.
class BrilhoCapa extends StatefulWidget {
  const BrilhoCapa({
    super.key,
    required this.musica,
    required this.centroY,
    required this.larguraRaio,
    required this.alturaRaio,
    required this.fim,
  });

  final MusicaModel? musica;
  // Posição e tamanho da elipse, em fração da tela
  final double centroY;
  final double larguraRaio;
  final double alturaRaio;
  // Onde a luz some, em fração do raio
  final double fim;

  @override
  State<BrilhoCapa> createState() => _BrilhoCapaState();
}

class _BrilhoCapaState extends State<BrilhoCapa> {
  // Cor tirada da imagem de verdade, quando existe
  Color? _daImagem;

  @override
  void initState() {
    super.initState();
    _ler();
  }

  @override
  void didUpdateWidget(BrilhoCapa antigo) {
    super.didUpdateWidget(antigo);
    if (antigo.musica?.id != widget.musica?.id) _ler();
  }

  Future<void> _ler() async {
    _daImagem = null;
    final id = widget.musica?.id;
    if (id == null) return;
    final imagem = await _CacheCapas.ler(id, 100);
    if (imagem == null) return;
    try {
      final cores = await ColorScheme.fromImageProvider(
        provider: MemoryImage(imagem),
        dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
      );
      if (mounted && id == widget.musica?.id) {
        setState(() => _daImagem = cores.primary.withValues(alpha: 0.38));
      }
    } catch (_) {
      // Imagem com defeito: fica a cor padrão do álbum
    }
  }

  @override
  Widget build(BuildContext context) {
    final musica = widget.musica;
    final cor =
        _daImagem ??
        (musica == null
            ? AppColors.tinta(0)
            : EstiloCapa.daMusica(musica).brilho);
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: cor),
      duration: const Duration(milliseconds: 600),
      builder: (context, cor, _) => CustomPaint(
        size: Size.infinite,
        painter: _PintorBrilho(widget, cor ?? Colors.transparent),
      ),
    );
  }
}

class _PintorBrilho extends CustomPainter {
  _PintorBrilho(this.brilho, this.cor);

  final BrilhoCapa brilho;
  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..translate(size.width / 2, size.height * brilho.centroY)
      // Círculo de raio 1 esticado vira a elipse
      ..scale(size.width * brilho.larguraRaio, size.height * brilho.alturaRaio);
    canvas.drawCircle(
      Offset.zero,
      1,
      Paint()
        ..shader = RadialGradient(
          colors: [cor, cor.withValues(alpha: 0)],
          stops: [0, brilho.fim],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1)),
    );
  }

  @override
  bool shouldRepaint(_PintorBrilho antigo) => antigo.cor != cor;
}
