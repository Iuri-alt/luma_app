import 'package:material_ui/material_ui.dart';
import 'package:luma_app/theme/app_colors.dart';

// Tema do Material com as cores atuais de AppColors e a fonte Archivo
ThemeData criarTema() {
  final brilho = AppColors.escuro ? Brightness.dark : Brightness.light;
  final base = ThemeData(brightness: brilho, fontFamily: 'Archivo');
  final texto = base.textTheme.bodyMedium!.copyWith(
    color: AppColors.textPrimary,
    fontSize: 14,
    height: 1.3,
    letterSpacing: 0,
  );
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brilho,
      primary: AppColors.primary,
      onPrimary: AppColors.sobrePrimary,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
    ),
    textTheme: base.textTheme.copyWith(
      bodyMedium: texto,
      bodyLarge: texto.copyWith(fontSize: 15),
    ),
    highlightColor: AppColors.veu(0.04),
    splashColor: AppColors.veu(0.06),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: AppColors.primary,
      selectionColor: AppColors.tinta(0.4),
      selectionHandleColor: AppColors.primary,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: texto.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
      contentTextStyle: texto.copyWith(color: AppColors.textSecondary),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.segmento,
      contentTextStyle: texto,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}
