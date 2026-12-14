import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_colors.dart';

enum ModoRepetir { desligado, fila, musica }

enum OrdemBiblioteca {
  recentes('Adicionadas recentemente'),
  nome('Nome'),
  artista('Artista');

  const OrdemBiblioteca(this.rotulo);
  final String rotulo;
}

// O que entra na biblioteca. Imutável: mudou alguma coisa, é outro objeto.
class FiltrosBiblioteca {
  const FiltrosBiblioteca({
    this.pastasIncluidas = const {},
    this.pastasIgnoradas = const {},
    this.formatosDesligados = const {},
    this.ignorarCurtos = true,
  });

  // Só exceções: pasta sem escolha do usuário segue a regra padrão (entra se
  // tiver música). Assim pasta nova com música aparece sozinha.
  final Set<String> pastasIncluidas;
  final Set<String> pastasIgnoradas;
  final Set<String> formatosDesligados;
  final bool ignorarCurtos;
}

// Preferências do usuário: tema, modos do player, EQ e filtros da biblioteca
class ConfiguracoesService extends ChangeNotifier {
  static const _chaveTema = 'luma_tema_escuro';
  static const _chaveAleatorio = 'luma_aleatorio';
  static const _chaveRepetir = 'luma_repetir';
  static const _chaveEqLigado = 'luma_eq_ligado';
  static const _chaveEqPreset = 'luma_eq_preset';
  static const _chaveEqGanhos = 'luma_eq_ganhos';
  static const _chaveOrdem = 'luma_ordem_biblioteca';
  static const _chavePastasIncluidas = 'luma_pastas_incluidas';
  static const _chavePastasIgnoradas = 'luma_pastas_ignoradas';
  static const _chaveFormatosDesligados = 'luma_formatos_desligados';
  static const _chaveIgnorarCurtos = 'luma_ignorar_curtos';
  static const _chaveUltimoScan = 'luma_ultimo_scan_ms';

  bool _temaEscuro = true;
  bool _aleatorio = false;
  ModoRepetir _repetir = ModoRepetir.desligado;
  bool _eqLigado = false;
  String _eqPreset = 'Normal';
  List<double> _eqGanhos = [];
  OrdemBiblioteca _ordem = OrdemBiblioteca.recentes;
  FiltrosBiblioteca _filtros = const FiltrosBiblioteca();
  DateTime? _ultimoScan;

  bool get temaEscuro => _temaEscuro;
  bool get aleatorio => _aleatorio;
  ModoRepetir get repetir => _repetir;
  bool get eqLigado => _eqLigado;
  String get eqPreset => _eqPreset;
  List<double> get eqGanhos => List.unmodifiable(_eqGanhos);

  OrdemBiblioteca get ordem => _ordem;
  FiltrosBiblioteca get filtros => _filtros;
  DateTime? get ultimoScan => _ultimoScan;

  Future<void> carregar() async {
    final prefs = await SharedPreferences.getInstance();
    // Cada chave lida separada: um valor com defeito não derruba as outras
    _temaEscuro = _ler(() => prefs.getBool(_chaveTema), true);
    _aleatorio = _ler(() => prefs.getBool(_chaveAleatorio), false);
    _repetir = _ler(
      () => ModoRepetir.values.firstWhere(
        (m) => m.name == prefs.getString(_chaveRepetir),
        orElse: () => ModoRepetir.desligado,
      ),
      ModoRepetir.desligado,
    );
    _eqLigado = _ler(() => prefs.getBool(_chaveEqLigado), false);
    _eqPreset = _ler(() => prefs.getString(_chaveEqPreset), 'Normal');
    _eqGanhos = _ler(
      () => prefs.getStringList(_chaveEqGanhos)?.map(double.parse).toList(),
      <double>[],
    );
    _ordem = _ler(
      () => OrdemBiblioteca.values.firstWhere(
        (o) => o.name == prefs.getString(_chaveOrdem),
      ),
      OrdemBiblioteca.recentes,
    );
    Set<String> conjunto(String chave) =>
        _ler(() => prefs.getStringList(chave)?.toSet(), <String>{});
    _filtros = FiltrosBiblioteca(
      pastasIncluidas: conjunto(_chavePastasIncluidas),
      pastasIgnoradas: conjunto(_chavePastasIgnoradas),
      formatosDesligados: conjunto(_chaveFormatosDesligados),
      ignorarCurtos: _ler(() => prefs.getBool(_chaveIgnorarCurtos), true),
    );
    final scanMs = _ler(() => prefs.getInt(_chaveUltimoScan), 0);
    _ultimoScan = scanMs == 0
        ? null
        : DateTime.fromMillisecondsSinceEpoch(scanMs);
    AppColors.escuro = _temaEscuro;
    notifyListeners();
  }

  T _ler<T>(T? Function() leitura, T padrao) {
    try {
      return leitura() ?? padrao;
    } catch (_) {
      return padrao;
    }
  }

  Future<void> definirTemaEscuro(bool valor) async {
    _temaEscuro = valor;
    AppColors.escuro = valor;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_chaveTema, valor);
  }

  Future<void> definirAleatorio(bool valor) async {
    _aleatorio = valor;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_chaveAleatorio, valor);
  }

  Future<void> definirRepetir(ModoRepetir modo) async {
    _repetir = modo;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_chaveRepetir, modo.name);
  }

  Future<void> definirEq({
    bool? ligado,
    String? preset,
    List<double>? ganhos,
  }) async {
    _eqLigado = ligado ?? _eqLigado;
    _eqPreset = preset ?? _eqPreset;
    _eqGanhos = ganhos != null ? List.of(ganhos) : _eqGanhos;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_chaveEqLigado, _eqLigado);
    await prefs.setString(_chaveEqPreset, _eqPreset);
    await prefs.setStringList(
      _chaveEqGanhos,
      _eqGanhos.map((g) => g.toString()).toList(),
    );
  }

  // =========================
  // BIBLIOTECA
  // =========================
  Future<void> definirOrdem(OrdemBiblioteca ordem) async {
    _ordem = ordem;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_chaveOrdem, ordem.name);
  }

  Future<void> definirFiltros({
    Set<String>? pastasIncluidas,
    Set<String>? pastasIgnoradas,
    Set<String>? formatosDesligados,
    bool? ignorarCurtos,
  }) async {
    final novos = _filtros = FiltrosBiblioteca(
      pastasIncluidas: pastasIncluidas ?? _filtros.pastasIncluidas,
      pastasIgnoradas: pastasIgnoradas ?? _filtros.pastasIgnoradas,
      formatosDesligados: formatosDesligados ?? _filtros.formatosDesligados,
      ignorarCurtos: ignorarCurtos ?? _filtros.ignorarCurtos,
    );
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _chavePastasIncluidas,
      novos.pastasIncluidas.toList(),
    );
    await prefs.setStringList(
      _chavePastasIgnoradas,
      novos.pastasIgnoradas.toList(),
    );
    await prefs.setStringList(
      _chaveFormatosDesligados,
      novos.formatosDesligados.toList(),
    );
    await prefs.setBool(_chaveIgnorarCurtos, novos.ignorarCurtos);
  }

  Future<void> registrarScan(DateTime quando) async {
    _ultimoScan = quando;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_chaveUltimoScan, quando.millisecondsSinceEpoch);
  }
}
