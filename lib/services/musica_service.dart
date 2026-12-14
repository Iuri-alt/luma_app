import 'package:flutter/foundation.dart';

import 'armazenamento_service.dart';
import 'configuracoes_service.dart';
import 'dispositivo_service.dart';
import '../functions/luma_functions.dart';
import '../functions/pastas_aparelho.dart';
import '../models/album_dispositivo_model.dart';
import '../models/musica_model.dart';

// Avisa os ouvintes quando termina de ler as músicas do aparelho e quando os
// filtros da tela Pastas mudam o que entra na biblioteca
class MusicaService extends ChangeNotifier {
  MusicaService({
    ArmazenamentoService? armazenamento,
    this._configuracoes,
    this.dispositivo = const DispositivoService(),
  }) : _armazenamentoService = armazenamento ?? ArmazenamentoService() {
    _configuracoes?.addListener(_aoMudarConfig);
  }

  final ArmazenamentoService _armazenamentoService;
  // Sem configurações (testes) não há filtro de formato, pasta ou duração
  final ConfiguracoesService? _configuracoes;
  final DispositivoService dispositivo;

  // Última leitura do aparelho, sem filtros. Continua valendo enquanto uma
  // nova leitura não termina, para a tela não piscar.
  List<MusicaModel> _arquivos = const [];
  List<AlbumDispositivoModel> _albunsLidos = const [];
  bool _desatualizado = true;
  Future<void>? _leitura;
  late FiltrosBiblioteca? _filtros = _configuracoes?.filtros;
  List<MusicaModel>? _musicas;

  // 0 a 1 durante o scan, null quando parado
  final progressoScan = ValueNotifier<double?>(null);

  // Todos os áudios do aparelho, mesmo os deixados de fora da biblioteca
  List<MusicaModel> get arquivos => _arquivos;
  // O que aparece na biblioteca
  List<MusicaModel> get musicas => _musicas ??= _filtrar();
  List<AlbumDispositivoModel> get albuns =>
      ajustarContagemAlbuns(_albunsLidos, musicas);

  List<MusicaModel> _filtrar() {
    final filtros = _filtros;
    return filtros == null
        ? _arquivos.where((m) => m.ehMusica).toList()
        : filtrarMusicas(_arquivos, filtros);
  }

  void _aoMudarConfig() {
    final novos = _configuracoes!.filtros;
    if (identical(novos, _filtros)) return;
    _filtros = novos;
    _musicas = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _configuracoes?.removeListener(_aoMudarConfig);
    progressoScan.dispose();
    super.dispose();
  }

  // Pedido de permissão em andamento. Duas telas pedindo juntas esperam o
  // mesmo pedido: o Android não aceita dois ao mesmo tempo.
  Future<bool>? _pedidoPermissao;

  Future<bool> garantirPermissao() {
    return _pedidoPermissao ??= _pedirPermissao().whenComplete(
      () => _pedidoPermissao = null,
    );
  }

  Future<bool> _pedirPermissao() async {
    // Verificar permissões de armazenamento e pedir se ainda não tiver
    final permitido =
        await _armazenamentoService.verificarPermissao() ||
        await _armazenamentoService.solicitarPermissao();
    // Notificações só depois: o Android não aceita dois pedidos ao mesmo tempo
    if (permitido) {
      try {
        await _armazenamentoService.solicitarNotificacoes();
      } catch (_) {
        // Sem notificação a música ainda toca
      }
    }
    return permitido;
  }

  void recarregar() => _desatualizado = true;

  Future<List<MusicaModel>> buscarMusicas() async {
    if (!await _atualizar()) return [];
    return musicas;
  }

  Future<List<AlbumDispositivoModel>> buscarAlbuns() async {
    if (!await _atualizar()) return [];
    return albuns;
  }

  // Lê o aparelho se for preciso. Devolve false sem permissão.
  Future<bool> _atualizar() async {
    if (!_desatualizado) return true;
    if (!await garantirPermissao()) return false;
    // Várias telas pedindo juntas esperam a mesma leitura
    await (_leitura ??= _ler().whenComplete(() => _leitura = null));
    return true;
  }

  Future<void> _ler() async {
    final musicas = await dispositivo.musicas();
    final albuns = await dispositivo.albuns();
    _arquivos = musicas;
    _albunsLidos = albuns;
    _musicas = null;
    _desatualizado = false;
    notifyListeners();
  }

  // Pede para o Android procurar arquivos novos e relê a biblioteca.
  // Devolve false se não houver permissão ou a leitura falhar.
  Future<bool> escanear() async {
    if (progressoScan.value != null) return true;
    progressoScan.value = 0;
    try {
      if (!await garantirPermissao()) return false;
      final pastas = await _pastasParaEscanear();
      for (var i = 0; i < pastas.length; i++) {
        await dispositivo.escanear(pastas[i]);
        progressoScan.value = (i + 1) / (pastas.length + 1);
      }
      recarregar();
      await _atualizar();
      await _configuracoes?.registrarScan(DateTime.now());
      return true;
    } catch (_) {
      return false;
    } finally {
      progressoScan.value = null;
    }
  }

  // Pastas já escolhidas + Music e Download de cada volume, onde costuma
  // aparecer pasta nova. O scan entra nas subpastas, então tira as repetidas.
  Future<List<String>> _pastasParaEscanear() async {
    final volumes = await dispositivo.armazenamentos();
    final todas = {
      for (final v in volumes) ...['${v.raiz}/Music', '${v.raiz}/Download'],
      for (final m in musicas) diretorioDe(m.caminho),
    };
    return [
      for (final p in todas)
        if (!todas.any((outra) => outra != p && p.startsWith('$outra/'))) p,
    ];
  }

  List<MusicaModel> musicasDoAlbum(List<MusicaModel> todas, int albumId) {
    return todas.where((m) => m.albumId == albumId).toList()..sort(
      (a, b) => normalizarTexto(a.titulo).compareTo(normalizarTexto(b.titulo)),
    );
  }
}
