import 'package:flutter/material.dart';
import '../constants/app_constants.dart';

/// Global dark ThemeData for Koutix (Context A — Home / Discovery).
class AppTheme {
  AppTheme._();

  static ThemeData get darkTheme => ThemeData(
        brightness: Brightness.dark,
        fontFamily: 'Inter',
        scaffoldBackgroundColor: AppConstants.darkBackground,
        colorScheme: const ColorScheme.dark(
          surface: AppConstants.darkSurface,
          primary: AppConstants.darkAccent,
          onPrimary: AppConstants.darkBackground,
          onSurface: AppConstants.darkTextPrimary,
          outline: AppConstants.darkCardBorder,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppConstants.darkBackground,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            fontFamily: 'Inter',
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppConstants.darkTextPrimary,
          ),
          iconTheme: IconThemeData(color: AppConstants.darkTextPrimary),
        ),
        cardTheme: CardThemeData(
          color: AppConstants.darkCardBg,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.radiusCard),
            side: const BorderSide(color: AppConstants.darkCardBorder),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppConstants.darkAccent,
            foregroundColor: AppConstants.darkBackground,
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppConstants.radiusSmall),
            ),
            textStyle: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppConstants.darkSurface,
          hintStyle: const TextStyle(
            fontFamily: 'Inter',
            color: AppConstants.darkTextSecondary,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppConstants.radiusSmall),
            borderSide: const BorderSide(color: AppConstants.darkCardBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppConstants.radiusSmall),
            borderSide: const BorderSide(color: AppConstants.darkCardBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppConstants.radiusSmall),
            borderSide: const BorderSide(color: AppConstants.darkAccent, width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        textTheme: const TextTheme(
          headlineLarge: TextStyle(fontFamily: 'Inter', fontSize: 28, fontWeight: FontWeight.w700, color: AppConstants.darkTextPrimary),
          headlineMedium: TextStyle(fontFamily: 'Inter', fontSize: 22, fontWeight: FontWeight.w700, color: AppConstants.darkTextPrimary),
          headlineSmall: TextStyle(fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.w600, color: AppConstants.darkTextPrimary),
          titleLarge: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600, color: AppConstants.darkTextPrimary),
          titleMedium: TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w600, color: AppConstants.darkTextPrimary),
          bodyLarge: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w400, color: AppConstants.darkTextPrimary),
          bodyMedium: TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w400, color: AppConstants.darkTextSecondary),
          bodySmall: TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w400, color: AppConstants.darkTextSecondary),
          labelLarge: TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600, color: AppConstants.darkAccent),
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: AppConstants.darkSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: AppConstants.darkSurface,
          contentTextStyle: const TextStyle(fontFamily: 'Inter', color: AppConstants.darkTextPrimary),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConstants.radiusSmall)),
          behavior: SnackBarBehavior.floating,
        ),
      );

  /// Generates a white/light ThemeData branded with a store's primary color (Context B).
  static ThemeData storeTheme(Color primaryColor) => ThemeData(
        brightness: Brightness.light,
        fontFamily: 'Inter',
        scaffoldBackgroundColor: AppConstants.lightBackground,
        colorScheme: ColorScheme.light(
          surface: AppConstants.lightSurface,
          primary: primaryColor,
          onPrimary: Colors.white,
          onSurface: AppConstants.lightTextPrimary,
          outline: AppConstants.lightBorder,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppConstants.lightBackground,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            fontFamily: 'Inter',
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppConstants.lightTextPrimary,
          ),
          iconTheme: IconThemeData(color: AppConstants.lightTextPrimary),
        ),
        cardTheme: CardThemeData(
          color: AppConstants.lightBackground,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.radiusCard),
            side: const BorderSide(color: AppConstants.lightBorder),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppConstants.radiusSmall),
            ),
            textStyle: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppConstants.lightSurface,
          hintStyle: const TextStyle(
            fontFamily: 'Inter',
            color: AppConstants.lightTextSecondary,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppConstants.radiusSmall),
            borderSide: const BorderSide(color: AppConstants.lightBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppConstants.radiusSmall),
            borderSide: const BorderSide(color: AppConstants.lightBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppConstants.radiusSmall),
            borderSide: BorderSide(color: primaryColor, width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        textTheme: const TextTheme(
          headlineLarge: TextStyle(fontFamily: 'Inter', fontSize: 28, fontWeight: FontWeight.w700, color: AppConstants.lightTextPrimary),
          headlineMedium: TextStyle(fontFamily: 'Inter', fontSize: 22, fontWeight: FontWeight.w700, color: AppConstants.lightTextPrimary),
          headlineSmall: TextStyle(fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.w600, color: AppConstants.lightTextPrimary),
          titleLarge: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600, color: AppConstants.lightTextPrimary),
          titleMedium: TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w600, color: AppConstants.lightTextPrimary),
          bodyLarge: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w400, color: AppConstants.lightTextPrimary),
          bodyMedium: TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w400, color: AppConstants.lightTextSecondary),
          bodySmall: TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w400, color: AppConstants.lightTextSecondary),
          labelLarge: TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600, color: AppConstants.lightTextPrimary),
        ),
        bottomSheetTheme: BottomSheetThemeData(
          backgroundColor: AppConstants.lightBackground,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: AppConstants.lightTextPrimary,
          contentTextStyle: const TextStyle(fontFamily: 'Inter', color: AppConstants.lightBackground),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppConstants.radiusSmall)),
          behavior: SnackBarBehavior.floating,
        ),
      );
}
