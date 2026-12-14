import '../models/musica_model.dart';
import '../services/configuracoes_service.dart' show FiltrosBiblioteca;
import 'luma_functions.dart';

// Pasta de verdade do aparelho, montada a partir do caminho dos áudios
class PastaAparelho {
  PastaAparelho(this.nome, this.caminho);

  final String nome;
  final String caminho;
  final List<PastaAparelho> subpastas = [];
  // Áudios direto nesta pasta (os das subpastas ficam nelas)
  final List<MusicaModel> arquivos = [];

  // Esta e todas as de dentro que têm áudio próprio
  Iterable<PastaAparelho> get comArquivos sync* {
    if (arquivos.isNotEmpty) yield this;
    for (final p in subpastas) {
      yield* p.comArquivos;
    }
  }

  int get totalArquivos =>
      comArquivos.fold(0, (soma, p) => soma + p.arquivos.length);

  int get totalBytes => comArquivos.fold(
    0,
    (soma, p) => p.arquivos.fold(soma, (s, m) => s + m.tamanho),
  );
}

enum EstadoPasta { nenhuma, parcial, todas }

String diretorioDe(String caminho) {
  final barra = caminho.lastIndexOf('/');
  return barra <= 0 ? '/' : caminho.substring(0, barra);
}

String nomeDoDiretorio(String diretorio) {
  final partes = _partesAmigaveis(diretorio);
  return partes.last;
}

final _raizVolume = RegExp(r'^/storage/(emulated/\d+|[^/]+)');

String _raizDe(String caminho) => _raizVolume.stringMatch(caminho) ?? '';

bool ehCartaoSd(String caminho) {
  final raiz = _raizDe(caminho);
  return raiz.isNotEmpty && !raiz.startsWith('/storage/emulated');
}

List<String> _partesAmigaveis(String diretorio) => [
  ehCartaoSd(diretorio) ? 'Cartão SD' : 'Interno',
  ...diretorio
      .substring(_raizDe(diretorio).length)
      .split('/')
      .where((p) => p.isNotEmpty),
];

// '/storage/emulated/0/Music/FLAC' -> '/Interno/Music/FLAC'
String caminhoAmigavel(String diretorio) =>
    '/${_partesAmigaveis(diretorio).join('/')}';

// 'Interno / … / FLAC'
String caminhoCurto(String diretorio) {
  final p = _partesAmigaveis(diretorio);
  return (p.length > 2 ? [p.first, '…', p.last] : p).join(' / ');
}

// Uma árvore para a memória interna e outra para o cartão SD
({PastaAparelho interno, PastaAparelho cartao}) montarPastas(
  List<MusicaModel> arquivos,
) {
  final interno = PastaAparelho('Interno', '/storage/emulated/0');
  final cartao = PastaAparelho('Cartão SD', '/storage');
  for (final m in arquivos) {
    final diretorio = diretorioDe(m.caminho);
    var pasta = ehCartaoSd(diretorio) ? cartao : interno;
    var caminho = _raizDe(diretorio);
    for (final parte in _partesAmigaveis(diretorio).skip(1)) {
      caminho = '$caminho/$parte';
      var filha = pasta.subpastas
          .where((p) => p.caminho == caminho)
          .firstOrNull;
      if (filha == null) {
        filha = PastaAparelho(parte, caminho);
        pasta.subpastas.add(filha);
      }
      pasta = filha;
    }
    pasta.arquivos.add(m);
  }
  void ordenar(PastaAparelho pasta) {
    pasta.subpastas
      ..sort(
        (a, b) => normalizarTexto(a.nome).compareTo(normalizarTexto(b.nome)),
      )
      ..forEach(ordenar);
  }

  ordenar(interno);
  ordenar(cartao);
  return (interno: interno, cartao: cartao);
}

String _chave(PastaAparelho pasta) => diretorioDe(pasta.arquivos.first.caminho);

bool _padrao(PastaAparelho pasta) => pasta.arquivos.any((m) => m.ehMusica);

// Vale para uma pasta com áudio próprio
bool pastaLigada(PastaAparelho pasta, FiltrosBiblioteca filtros) {
  final chave = _chave(pasta);
  if (filtros.pastasIncluidas.contains(chave)) return true;
  if (filtros.pastasIgnoradas.contains(chave)) return false;
  return _padrao(pasta);
}

EstadoPasta estadoDaPasta(
  Iterable<PastaAparelho> comArquivos,
  FiltrosBiblioteca filtros,
) {
  final ligadas = comArquivos.where((p) => pastaLigada(p, filtros)).length;
  if (ligadas == 0) return EstadoPasta.nenhuma;
  return ligadas == comArquivos.length
      ? EstadoPasta.todas
      : EstadoPasta.parcial;
}

// Guarda só o que foge do padrão, para os conjuntos ficarem pequenos
({Set<String> incluidas, Set<String> ignoradas}) marcarPastas(
  Iterable<PastaAparelho> comArquivos,
  bool ligar,
  FiltrosBiblioteca filtros,
) {
  final incluidas = {...filtros.pastasIncluidas};
  final ignoradas = {...filtros.pastasIgnoradas};
  for (final p in comArquivos) {
    final chave = _chave(p);
    incluidas.remove(chave);
    ignoradas.remove(chave);
    if (ligar != _padrao(p)) (ligar ? incluidas : ignoradas).add(chave);
  }
  return (incluidas: incluidas, ignoradas: ignoradas);
}

const _duracaoMinimaMs = 30000;

// Aplica as escolhas da tela Pastas
List<MusicaModel> filtrarMusicas(
  List<MusicaModel> arquivos,
  FiltrosBiblioteca filtros,
) => [
  for (final m in arquivos)
    if (_pastaAceita(m, filtros) &&
        !filtros.formatosDesligados.contains(formatoDe(m)) &&
        // Duração 0 é desconhecida, não curta
        !(filtros.ignorarCurtos &&
            m.duracao > 0 &&
            m.duracao < _duracaoMinimaMs))
      m,
];

bool _pastaAceita(MusicaModel m, FiltrosBiblioteca filtros) {
  final diretorio = diretorioDe(m.caminho);
  if (filtros.pastasIncluidas.contains(diretorio)) return true;
  return m.ehMusica && !filtros.pastasIgnoradas.contains(diretorio);
}
