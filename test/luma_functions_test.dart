import 'package:flutter_test/flutter_test.dart';
import 'package:luma_app/functions/luma_functions.dart';
import 'package:luma_app/models/album_dispositivo_model.dart';
import 'package:luma_app/models/musica_model.dart';
import 'package:luma_app/models/pasta_model.dart';
import 'package:luma_app/services/configuracoes_service.dart';
import 'package:luma_app/services/dispositivo_service.dart';
import 'package:luma_app/services/musica_service.dart';

import 'fakes.dart';

MusicaModel _musica(int id, String titulo, {int duracao = 10, int? albumId}) =>
    MusicaModel(
      id: id,
      titulo: titulo,
      artista: 'Y',
      album: 'Z',
      caminho: '/$id',
      duracao: duracao,
      tamanho: 1,
      albumId: albumId,
    );

void main() {
  test('formatarDuracao usa m:ss e mostra horas só quando há', () {
    expect(formatarDuracao(const Duration(minutes: 3, seconds: 7)), '3:07');
    expect(formatarDuracao(const Duration(seconds: 62 * 60 + 5)), '1:02:05');
  });

  test('siglaDe usa iniciais ou o número', () {
    expect(siglaDe('Linhas Retas'), 'LR');
    expect(siglaDe('Grade 12'), '12');
    expect(siglaDe('ângulo'), 'Â');
    expect(siglaDe('(Ao Vivo)'), 'AV');
    expect(siglaDe('...'), '?');
  });

  test('formatoDe separa ALAC de AAC pelo bitrate', () {
    MusicaModel m(String caminho, int kbps) => musicaFalsa(
      1,
      'A',
      caminho: caminho,
      duracao: 100000,
      tamanho: kbps * 12500,
    );
    expect(formatoDe(m('/a.flac', 900)), 'FLAC');
    expect(formatoDe(m('/a.m4a', 256)), 'AAC');
    expect(formatoDe(m('/a.m4a', 900)), 'ALAC');
    expect(formatoDe(m('/a.opus', 128)), 'OGG');
    expect(descreverTecnica(m('/a.mp3', 320)), 'MP3 · 320 kbps');
    expect(
      descreverTecnica(
        m('/a.flac', 900),
        const DetalhesAudio(taxaAmostragem: 96000, bits: 24),
      ),
      'FLAC · 24-bit / 96 kHz',
    );
  });

  test('ordenarMusicas por recentes, nome e artista', () {
    final lista = [
      musicaFalsa(1, 'Beta', artista: 'Zé', adicionadaEm: 1),
      musicaFalsa(2, 'Água', artista: 'Ana', adicionadaEm: 3),
      musicaFalsa(3, 'Casa', artista: 'Ana', adicionadaEm: 2),
    ];
    List<int> ids(OrdemBiblioteca o) => [
      for (final m in ordenarMusicas(lista, o)) m.id,
    ];
    expect(ids(OrdemBiblioteca.recentes), [2, 3, 1]);
    expect(ids(OrdemBiblioteca.nome), [2, 1, 3]);
    expect(ids(OrdemBiblioteca.artista), [2, 3, 1]);
  });

  test('descreverScan compara dias do calendário', () {
    final agora = DateTime(2026, 5, 10, 1);
    expect(descreverScan(null, agora), 'Nunca escaneado');
    expect(descreverScan(DateTime(2026, 5, 10), agora), 'Último scan: hoje');
    expect(
      descreverScan(DateTime(2026, 5, 9, 23), agora),
      'Último scan: ontem',
    );
    expect(
      descreverScan(DateTime(2026, 5, 1), agora),
      'Último scan: há 9 dias',
    );
  });

  test('normalizarTexto tira acento e caixa', () {
    expect(normalizarTexto('Canção ÁGUA'), 'cancao agua');
  });

  test(
    'resolverMusicas acha por id, depois por metadados, e mantém perdidas',
    () {
      final aparelho = [_musica(1, 'X'), _musica(99, 'Movida', duracao: 20)];
      final refs = [
        MusicaRef(id: 1, titulo: 'X', artista: 'Y', duracao: 10),
        MusicaRef(id: 5, titulo: 'Movida', artista: 'Y', duracao: 20),
        MusicaRef(id: 6, titulo: 'Sumiu', artista: 'Y', duracao: 30),
      ];
      final r = resolverMusicas(refs, aparelho);
      expect(r.encontradas.map((m) => m.id), [1, 99]);
      expect(r.refsAtualizadas.map((m) => m.id), [1, 99, 6]);
    },
  );

  test('musicasDoAlbum filtra pelo album e ordena por titulo', () {
    final todas = [
      _musica(1, 'Zebra', albumId: 5),
      _musica(2, 'Outra', albumId: 9),
      _musica(3, 'Água', albumId: 5),
    ];
    final r = MusicaService().musicasDoAlbum(todas, 5);
    expect(r.map((m) => m.id), [3, 1]);
  });

  test('ajustarContagemAlbuns conta só músicas e tira álbum vazio', () {
    final albuns = [
      AlbumDispositivoModel(
        id: 5,
        nome: 'A',
        artista: 'X',
        quantidadeMusicas: 12,
      ),
      AlbumDispositivoModel(
        id: 9,
        nome: 'B',
        artista: 'X',
        quantidadeMusicas: 3,
      ),
    ];
    final musicas = [_musica(1, 'a', albumId: 5), _musica(2, 'b', albumId: 5)];
    final r = ajustarContagemAlbuns(albuns, musicas);
    expect(r.single.id, 5);
    expect(r.single.quantidadeMusicas, 2);
  });

  test('formatarTamanho usa B, KB, MB e GB', () {
    expect(formatarTamanho(512), '512 B');
    expect(formatarTamanho(1536), '1,5 KB');
    expect(formatarTamanho(350 * 1024 * 1024), '350,0 MB');
    expect(formatarTamanho(1288490189), '1,2 GB');
  });

  test('ganhosDoPreset nas 5 bandas padrão usa a curva exata', () {
    expect(ganhosDoPreset('Rock', [60, 230, 910, 3600, 14000], -15, 15), [
      5,
      2,
      -2,
      2,
      5,
    ]);
    expect(
      ganhosDoPreset('Normal', [60, 230, 910, 3600, 14000], -15, 15),
      everyElement(0),
    );
  });

  test('ganhosDoPreset interpola outras bandas e respeita limites', () {
    final g = ganhosDoPreset('Grave', [30, 145, 14000], -3, 3);
    expect(g[0], 3); // abaixo de 60 Hz usa o valor de 60 Hz (6), limitado a 3
    expect(g[1], closeTo(3, 0.01)); // entre 6 e 4, limitado a 3
    expect(g[2], 0);
    expect(presetsEq.first, 'Normal');
  });

  test('formatarFrequencia usa Hz e kHz', () {
    expect(formatarFrequencia(60), '60 Hz');
    expect(formatarFrequencia(910), '910 Hz');
    expect(formatarFrequencia(3600), '3,6 kHz');
    expect(formatarFrequencia(14000), '14 kHz');
  });
}
