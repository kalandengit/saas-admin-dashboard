import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// App theme — Material 3, Inter font, matching the web dashboard's design language.
/// Status colors align with the web: running=green, stopped=amber, error=red.
class AppTheme {
  AppTheme._();

  static const Color primary = Color(0xFF2563EB);
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFD97706);
  static const Color error = Color(0xFFDC2626);
  static const Color neutral = Color(0xFF6B7280);

  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primary,
          brightness: Brightness.light,
        ),
        textTheme: GoogleFonts.interTextTheme(ThemeData.light().textTheme),
        appBarTheme: AppBarTheme(
          centerTitle: false,
          backgroundColor: ColorScheme.fromSeed(seedColor: primary).primary,
          foregroundColor: Colors.white,
        ),
        cardTheme: CardThemeData(
          elevation: 1,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );

  static ThemeData get darkTheme => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primary,
          brightness: Brightness.dark,
        ),
        textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
        appBarTheme: AppBarTheme(
          centerTitle: false,
          backgroundColor: ColorScheme.fromSeed(seedColor: primary, brightness: Brightness.dark).primary,
          foregroundColor: Colors.white,
        ),
        cardTheme: CardThemeData(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );

  /// Returns the appropriate color for a project status string.
  static Color statusColor(String status) {
    switch (status) {
      case 'running':
        return success;
      case 'stopped':
        return warning;
      case 'error':
        return error;
      default:
        return neutral;
    }
  }

  /// Returns an icon for a project status string.
  static IconData statusIcon(String status) {
    switch (status) {
      case 'running':
        return Icons.play_circle_fill;
      case 'stopped':
        return Icons.pause_circle_filled;
      case 'error':
        return Icons.error;
      case 'not-deployed':
        return Icons.cloud_off;
      default:
        return Icons.help_outline;
    }
  }
}
