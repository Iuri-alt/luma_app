class MusicaModel {
  final int id;
  final String titulo;
  final String artista;
  final String album;
  final String caminho;
  final int duracao;
  final int tamanho;
  final int? albumId;
  // Quando entrou no aparelho (segundos desde 1970, 0 = desconhecido)
  final int adicionadaEm;
  // false para toques, notificações, podcasts e áudios de mensagem
  final bool ehMusica;

  MusicaModel({
    required this.id,
    required this.titulo,
    required this.artista,
    required this.album,
    required this.duracao,
    required this.caminho,
    required this.tamanho,
    this.albumId,
    this.adicionadaEm = 0,
    this.ehMusica = true,
  });
}
