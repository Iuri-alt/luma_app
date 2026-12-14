import 'package:flutter_test/flutter_test.dart';
import 'package:luma_app/functions/pastas_aparelho.dart';
import 'package:luma_app/services/configuracoes_service.dart';

import 'fakes.dart';

const _i = '/storage/emulated/0';
const _sd = '/storage/1A2B-3C4D';

final _arquivos = [
  musicaFalsa(1, 'A', caminho: '$_i/Music/FLAC/a.flac', tamanho: 100),
  musicaFalsa(2, 'B', caminho: '$_i/Music/MP3/b.mp3', tamanho: 50),
  musicaFalsa(3, 'C', caminho: '$_i/Music/c.mp3'),
  musicaFalsa(4, 'D', caminho: '$_i/WhatsApp/d.opus', ehMusica: false),
  musicaFalsa(5, 'E', caminho: '$_sd/Music/e.ogg'),
  musicaFalsa(6, 'F', caminho: '$_i/Music/MP3/f.mp3', duracao: 12000),
];

void main() {
  List<int> ids(FiltrosBiblioteca f) => [
    for (final m in filtrarMusicas(_arquivos, f)) m.id,
  ];

  test('caminhos viram nomes amigáveis', () {
    expect(caminhoAmigavel('$_i/Music/FLAC'), '/Interno/Music/FLAC');
    expect(caminhoAmigavel('$_sd/Music'), '/Cartão SD/Music');
    expect(caminhoCurto('$_i/Music/FLAC'), 'Interno / … / FLAC');
    expect(caminhoCurto('$_i/Music'), 'Interno / Music');
    expect(nomeDoDiretorio(_i), 'Interno');
  });

  test('montarPastas separa volumes e soma as subpastas', () {
    final (:interno, :cartao) = montarPastas(_arquivos);
    expect(interno.subpastas.map((p) => p.nome), ['Music', 'WhatsApp']);
    final music = interno.subpastas.first;
    expect(music.subpastas.map((p) => p.nome), ['FLAC', 'MP3']);
    expect(music.arquivos.map((m) => m.id), [3]);
    expect(music.totalArquivos, 4);
    expect(music.totalBytes, 152);
    expect(cartao.subpastas.single.caminho, '$_sd/Music');
  });

  test('padrão: só pastas com música, sem áudio curto', () {
    expect(ids(const FiltrosBiblioteca()), [1, 2, 3, 5]);
    expect(ids(const FiltrosBiblioteca(ignorarCurtos: false)), [1, 2, 3, 5, 6]);
    expect(ids(const FiltrosBiblioteca(formatosDesligados: {'OGG', 'FLAC'})), [
      2,
      3,
    ]);
  });

  test('marcar e desmarcar pastas guarda só as exceções', () {
    final interno = montarPastas(_arquivos).interno;
    final [music, whats] = interno.subpastas;
    var filtros = const FiltrosBiblioteca();
    void marcar(PastaAparelho p, bool ligar) {
      final n = marcarPastas(p.comArquivos, ligar, filtros);
      filtros = FiltrosBiblioteca(
        pastasIncluidas: n.incluidas,
        pastasIgnoradas: n.ignoradas,
      );
    }

    expect(estadoDaPasta(whats.comArquivos, filtros), EstadoPasta.nenhuma);
    marcar(whats, true);
    expect(filtros.pastasIncluidas, {'$_i/WhatsApp'});
    expect(ids(filtros), contains(4));

    marcar(music.subpastas.first, false);
    expect(estadoDaPasta(music.comArquivos, filtros), EstadoPasta.parcial);
    expect(ids(filtros), isNot(contains(1)));

    marcar(music, true);
    marcar(whats, false);
    expect(filtros.pastasIncluidas, isEmpty);
    expect(filtros.pastasIgnoradas, isEmpty);
  });
}
