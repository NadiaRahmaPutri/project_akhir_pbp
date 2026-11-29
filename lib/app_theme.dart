import 'package:flutter/material.dart';

/// Tema biru-putih bergaya lembut (kartu putih bersudut bulat, tombol pil).
/// Semua warna ada di bagian atas ini.
class AppTheme {
  static const Color biru = Color(0xFF1F5FA8);
  static const Color biruMuda = Color(0xFFE4EEFB);
  static const Color bannerBiru = Color(0xFFDCE8F8);
  static const Color latar = Color(0xFFF4F8FD);
  static const Color garis = Color(0xFFDFE8F4);
  static const Color teksGelap = Color(0xFF12243F);
  static const Color teksRedup = Color(0xFF5B6B82);
  static const Color hijau = Color(0xFF2E9E6B);

  static ThemeData get light {
    final skema = ColorScheme.fromSeed(seedColor: biru).copyWith(
      primary: biru,
      onPrimary: Colors.white,
      primaryContainer: biruMuda,
      onPrimaryContainer: teksGelap,
      surface: Colors.white,
      onSurface: teksGelap,
      onSurfaceVariant: teksRedup,
      outline: garis,
      outlineVariant: garis,
    );

    OutlineInputBorder bentuk(Color warna, [double tebal = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: warna, width: tebal),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: skema,
      scaffoldBackgroundColor: latar,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: teksGelap,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: teksGelap,
          fontSize: 19,
          fontWeight: FontWeight.w600,
        ),
        shape: Border(bottom: BorderSide(color: garis)),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 12),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: garis),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 46),
          foregroundColor: biru,
          side: const BorderSide(color: biru),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: biru,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: bentuk(garis),
        enabledBorder: bentuk(garis),
        focusedBorder: bentuk(biru, 2),
        errorBorder: bentuk(skema.error),
        focusedErrorBorder: bentuk(skema.error, 2),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: biru,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: biruMuda,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        labelStyle: const TextStyle(
          color: teksGelap,
          fontWeight: FontWeight.w600,
        ),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: biru,
        textColor: teksGelap,
      ),
      dividerTheme: const DividerThemeData(color: garis, space: 1),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: biru,
        linearTrackColor: biruMuda,
        circularTrackColor: garis,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: teksGelap,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
