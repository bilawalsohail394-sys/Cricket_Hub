import 'package:flutter/material.dart';

class CricketHubTheme {
  CricketHubTheme._();

  static const Color carbon = Color(0xFF141414);
  static const Color secondaryCarbon = Color(0xFF1B1B1B);
  static const Color cardCarbon = Color(0xFF242424);
  static const Color elevatedCarbon = Color(0xFF2D2D2D);
  static const Color volt = Color(0xFFD4FF3F);
  static const Color offWhite = Color(0xFFF5F5F5);
  static const Color secondaryTextDark = Color(0xFFA3A3A3);
  static const Color borderDark = Color(0xFF383838);
  static const Color mutedVolt = Color(0xFF383E26);
  static const Color error = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);
  static const Color success = Color(0xFF22C55E);

  static const Color lightBackground = Color(0xFFF5F5F0);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightSecondaryText = Color(0xFF626262);
  static const Color lightBorder = Color(0xFFDDDDD5);
  static const Color darkAccentText = Color(0xFF465600);

  static ThemeData get light => _theme(Brightness.light);
  static ThemeData get dark => _theme(Brightness.dark);

  static ThemeData _theme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: isDark ? volt : carbon,
      onPrimary: isDark ? carbon : volt,
      secondary: volt,
      onSecondary: carbon,
      error: error,
      onError: offWhite,
      surface: isDark ? carbon : lightBackground,
      onSurface: isDark ? offWhite : carbon,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      dividerColor: isDark ? borderDark : lightBorder,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        centerTitle: false,
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? secondaryCarbon : lightCard,
        indicatorColor: isDark ? mutedVolt : volt,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? volt
                : (isDark ? secondaryTextDark : lightSecondaryText),
          );
        }),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      cardTheme: CardThemeData(
        color: isDark ? cardCarbon : lightCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: isDark ? borderDark : lightBorder),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: isDark ? volt : carbon,
          foregroundColor: isDark ? carbon : volt,
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: isDark ? offWhite : carbon,
          minimumSize: const Size(48, 48),
          side: BorderSide(color: isDark ? borderDark : lightBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: volt,
        foregroundColor: carbon,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? elevatedCarbon : lightCard,
        labelStyle: TextStyle(
          color: isDark ? secondaryTextDark : lightSecondaryText,
        ),
        hintStyle: TextStyle(
          color: isDark ? secondaryTextDark : lightSecondaryText,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: isDark ? borderDark : lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: isDark ? borderDark : lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: volt, width: 2),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: isDark ? cardCarbon : lightCard,
        selectedColor: volt,
        labelStyle: TextStyle(color: isDark ? offWhite : carbon),
        side: BorderSide(color: isDark ? borderDark : lightBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isDark ? elevatedCarbon : lightCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? elevatedCarbon : lightCard,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? elevatedCarbon : carbon,
        contentTextStyle: const TextStyle(color: offWhite),
        actionTextColor: volt,
        behavior: SnackBarBehavior.floating,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? volt
              : (isDark ? cardCarbon : lightCard),
        ),
        checkColor: WidgetStateProperty.all(carbon),
      ),
      textTheme: (isDark ? ThemeData.dark() : ThemeData.light()).textTheme.apply(
        bodyColor: isDark ? offWhite : carbon,
        displayColor: isDark ? offWhite : carbon,
      ),
    );
  }
}
