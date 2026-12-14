import 'package:material_ui/material_ui.dart';

class AppColors {
  // Tema atual. Trocado pelo ConfiguracoesService (switch na Config).
  static bool escuro = true;

  static Color _cor(int noEscuro, int noClaro) =>
      Color(escuro ? noEscuro : noClaro);

  // =========================
  // CORES DA MARCA (iguais nos dois temas)
  // =========================
  static const Color primary = Color(0xFFFF563C);
  // Parte já preenchida do botão de escanear
  static const Color primaryPalida = Color(0xFFFFC4B8);
  // Texto e ícones em cima da cor principal
  static const Color sobrePrimary = Color(0xFF0E0E10);
  // Bolinha dos interruptores
  static const Color claro = Color(0xFFF3F2F2);

  // =========================
  // FUNDOS
  // =========================
  static Color get background => _cor(0xFF0E0E10, 0xFFF5F3F2);
  // Cartões, listas e folhas
  static Color get surface => _cor(0xFF18181B, 0xFFFFFFFF);
  // Opção escolhida dentro de um controle segmentado
  static Color get segmento => _cor(0xFF2E2E33, 0xFFE6E2E1);
  static Color get miniPlayer => _cor(0xEB28282C, 0xF0FFFFFF);
  // Véu claro (ou escuro, no tema claro) dos botões e trilhas
  static Color veu(double opacidade) =>
      (escuro ? Colors.white : Colors.black).withValues(alpha: opacidade);
  // Fundo alaranjado dos itens ligados
  static Color tinta(double opacidade) => primary.withValues(alpha: opacidade);

  // =========================
  // TEXTOS
  // =========================
  static Color get textPrimary => _cor(0xFFF3F2F2, 0xFF201E1D);
  static Color get textoSuave => _cor(0xFFD7D3D3, 0xFF454140);
  static Color get textSecondary => _cor(0xFF9B9797, 0xFF6B6866);
  // Ícones discretos e abas desligadas
  static Color get apagado => _cor(0xFF7D7979, 0xFF85807E);
  static Color get selo => _cor(0xFFBAB6B6, 0xFF5A5654);
  // Laranja de texto: mais claro no escuro, mais fechado no claro
  static Color get destaque => _cor(0xFFFF9783, 0xFFC2341C);

  // =========================
  // LINHAS
  // =========================
  static Color get contorno => _cor(0xFF3A3A3F, 0xFFCFCAC8);
  static Color get bordaCaixa => _cor(0xFF605D5D, 0xFF9B9592);
  static Color get divisor => _cor(0xFF26262A, 0xFFE2DEDC);
}
