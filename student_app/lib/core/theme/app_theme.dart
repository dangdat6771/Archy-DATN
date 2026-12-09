import 'package:flutter/material.dart';

class AppTheme {
  // Brand Color Palette A — Candy Pop × Creative Studio (#7657E8)
  static const Color primary = Color(0xFF7657E8); // Tím chủ đạo
  static const Color primaryLight = Color(0xFFEEE9FF); // Nền tím nhạt
  static const Color primaryDark = Color(0xFF5134B8); // Tím đậm

  // Vibrant Accents per DESIGN_SYSTEM.md Palette A
  static const Color secondary = Color(0xFF35C9B3); // Xanh mint
  static const Color secondaryLight = Color(0xFFDDF8F2); // Mint nhạt
  static const Color coral = Color(0xFFFF7188); // Coral hồng
  static const Color coralLight = Color(0xFFFFE8EC);
  static const Color yellow = Color(0xFFFFD166); // Vàng nắng
  static const Color yellowLight = Color(0xFFFFF5D9);
  static const Color blue = Color(0xFF56B8FF); // Xanh dương
  static const Color blueLight = Color(0xFFE4F2FF);

  // Skill specialized colors
  static const Color listen = Color(0xFF3E8EF7);
  static const Color listenLight = Color(0xFFE4F0FF);
  static const Color speak = Color(0xFFF2577A);
  static const Color speakLight = Color(0xFFFFE8EE);

  // Convenient Aliases (backward compatibility)
  static const Color accentOrange = coral;
  static const Color accentOrangeLight = coralLight;
  static const Color accentCyan = blue;
  static const Color accentCyanLight = blueLight;
  static const Color accentPurple = primary;
  static const Color accentPurpleLight = primaryLight;
  static const Color accentEmerald = secondary;
  static const Color accentEmeraldLight = secondaryLight;
  static const Color accentAmber = yellow;
  static const Color accentAmberLight = yellowLight;
  static const Color sky = blue;
  static const Color creative = primary;
  static const Color amber = yellow;
  static const Color mint = secondary;

  // Neutral Colors (Soft Purple tinted)
  static const Color background = Color(0xFFF8F7FF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF1EEFF);
  static const Color textMain = Color(0xFF292544);
  static const Color textMuted = Color(0xFF69657D);
  static const Color textDisabled = Color(0xFF9692A5);
  static const Color border = Color(0xFFE6E2F0);
  static const Color icon = Color(0xFF514C68);

  // Status Colors
  static const Color success = Color(0xFF18866B);
  static const Color successBg = Color(0xFFDDF7EE);
  static const Color warning = Color(0xFF9A6500);
  static const Color warningBg = Color(0xFFFFF2CC);
  static const Color error = Color(0xFFC83D55);
  static const Color errorBg = Color(0xFFFFE6EB);
  static const Color info = Color(0xFF246CB5);
  static const Color infoBg = Color(0xFFE4F2FF);

  // Dynamic Gradients
  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFF7657E8), Color(0xFF9B7BFF), Color(0xFFB79CFF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient primaryGradient = heroGradient;

  static const LinearGradient speakingGradient = LinearGradient(
    colors: [Color(0xFFF2577A), Color(0xFFFF7188), Color(0xFFFFA1B3)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient creativeGradient = speakingGradient;

  static const LinearGradient listeningGradient = LinearGradient(
    colors: [Color(0xFF3E8EF7), Color(0xFF56B8FF), Color(0xFF7CC7FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient streakGradient = LinearGradient(
    colors: [Color(0xFFFF6F3C), Color(0xFFFF9F2E), Color(0xFFFFD166)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient warmGradient = streakGradient;

  static const LinearGradient successGradient = LinearGradient(
    colors: [Color(0xFF18866B), Color(0xFF35C9B3), Color(0xFF6DE0D0)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        surface: surface,
      ),
      scaffoldBackgroundColor: background,
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: textMain,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textMain,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
        iconTheme: IconThemeData(color: textMain),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: border, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        elevation: 4,
        indicatorColor: primaryLight,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: primary,
            );
          }
          return const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: textMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: primary, size: 26);
          }
          return const IconThemeData(color: textMuted, size: 24);
        }),
      ),
    );
  }
}
