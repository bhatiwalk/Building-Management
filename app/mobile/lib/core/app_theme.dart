import 'package:material_ui/material_ui.dart';

/// Colours and text styles from the app mockup.
class AppColors {
  static const Color navy = Color(0xFF16264A);
  static const Color navy2 = Color(0xFF2B4A86);
  static const Color text = Color(0xFF16264A);
  static const Color muted = Color(0xFF565F73);
  static const Color border = Color(0xFFDFE4EE);
  static const Color background = Color(0xFFF4F6FB);
  static const Color surface = Colors.white;
  static const Color soft = Color(0xFFEEF3FD);
  static const Color amberBg = Color(0xFFFFF5E8);
  static const Color amberInk = Color(0xFF8A5A11);
  static const Color greenBg = Color(0xFFE6F4EE);
  static const Color greenInk = Color(0xFF2B6B57);
  static const Color roseBg = Color(0xFFFDECEB);
  static const Color roseInk = Color(0xFF9C2F22);
}

class AppTheme {
  static ThemeData build() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.navy2,
        primary: AppColors.navy,
        surface: AppColors.surface,
      ),
      scaffoldBackgroundColor: AppColors.background,
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.text,
        displayColor: AppColors.text,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFFAFBFE),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: AppColors.border, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: AppColors.border, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: AppColors.navy2, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Color(0xFFC0392B), width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Color(0xFFC0392B), width: 1.5),
        ),
      ),
    );
  }

  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[Color(0xFF16264A), Color(0xFF1F3563), Color(0xFF28427A)],
  );

  static const LinearGradient buttonGradient = LinearGradient(
    colors: <Color>[Color(0xFF1C2F57), Color(0xFF2B4A86)],
  );
}
