import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Material 3 Light & AMOLED Pure Black Dark Mode Theme for UniTo
/// UniTo Red: #B71C1C / #E53935
final ThemeData appTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.light,
  colorScheme: ColorScheme.light(
    primary: Color(0xFFB71C1C), // UniTo Red
    onPrimary: Color(0xFFFFFFFF),
    secondary: Color(0xFFE53935), // Secondary Red shade
    onSecondary: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF212121),
  ),
  scaffoldBackgroundColor: Color(0xFFFFFFFF),
  appBarTheme: AppBarTheme(
    backgroundColor: Color(0xFFFFFFFF),
    foregroundColor: Color(0xFF212121),
    elevation: 0,
  ),
  cardColor: Color(0xFFFFF9F9),
  dividerColor: Color(0xFFE0E0E0),
  textTheme: GoogleFonts.plusJakartaSansTextTheme(ThemeData.light().textTheme),
);

/// AMOLED Pure Black Dark Theme
final ThemeData amoledTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  colorScheme: ColorScheme.dark(
    primary: Color(0xFFB71C1C), // UniTo Red
    onPrimary: Color(0xFFFFFFFF),
    secondary: Color(0xFFE53935),
    onSecondary: Color(0xFFFFFFFF),
    surface: Color(0xFF000000), // AMOLED Pure Black
    onSurface: Color(0xFFFFFFFF),
  ),
  scaffoldBackgroundColor: Color(0xFF000000),
  appBarTheme: AppBarTheme(
    backgroundColor: Color(0xFF000000),
    foregroundColor: Color(0xFFFFFFFF),
    elevation: 0,
  ),
  cardColor: Color(0xFF111111),
  dividerColor: Color(0xFF333333),
  textTheme: GoogleFonts.plusJakartaSansTextTheme(ThemeData.dark().textTheme),
);