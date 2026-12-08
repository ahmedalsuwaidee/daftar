import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder, CupertinoTextThemeData, CupertinoThemeData;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

/// The app font (IBM Plex Sans Arabic). On the web, the emoji subset is a
/// fallback because previews cannot reach a font CDN.
const kFontFamily = 'Plex';
const kFontFallback = kIsWeb ? ['AppSans', 'AppEmoji'] : <String>[];

/// iOS system colors (light / dark variants picked through [Palette]).
class AppColors {
  static const accent = Color(0xFF007AFF);
  static const accentDark = Color(0xFF0A84FF);
  static const income = Color(0xFF34C759);
  static const expense = Color(0xFFFF3B30);
  static const savings = Color(0xFF5856D6);
  static const warning = Color(0xFFFF9500);
  static const teal = Color(0xFF30B0C7);
  static const pink = Color(0xFFFF2D55);
}

/// Surface colors that Material's scheme has no slot for (grouped
/// backgrounds, hairlines, secondary labels), in the spirit of UIKit.
@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.groupedBg,
    required this.card,
    required this.cardRaised,
    required this.separator,
    required this.label,
    required this.secondaryLabel,
    required this.tertiaryLabel,
    required this.fill,
    required this.accent,
  });

  final Color groupedBg;
  final Color card;
  final Color cardRaised;
  final Color separator;
  final Color label;
  final Color secondaryLabel;
  final Color tertiaryLabel;
  final Color fill;
  final Color accent;

  static const light = Palette(
    groupedBg: Color(0xFFF2F2F7),
    card: Color(0xFFFFFFFF),
    cardRaised: Color(0xFFFFFFFF),
    separator: Color(0x4A3C3C43),
    label: Color(0xFF000000),
    secondaryLabel: Color(0x993C3C43),
    tertiaryLabel: Color(0x4D3C3C43),
    fill: Color(0x1F767680),
    accent: AppColors.accent,
  );

  static const dark = Palette(
    groupedBg: Color(0xFF000000),
    card: Color(0xFF1C1C1E),
    cardRaised: Color(0xFF2C2C2E),
    separator: Color(0x99545458),
    label: Color(0xFFFFFFFF),
    secondaryLabel: Color(0x99EBEBF5),
    tertiaryLabel: Color(0x4DEBEBF5),
    fill: Color(0x3D767680),
    accent: AppColors.accentDark,
  );

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(Palette? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return Palette(
      groupedBg: l(groupedBg, other.groupedBg),
      card: l(card, other.card),
      cardRaised: l(cardRaised, other.cardRaised),
      separator: l(separator, other.separator),
      label: l(label, other.label),
      secondaryLabel: l(secondaryLabel, other.secondaryLabel),
      tertiaryLabel: l(tertiaryLabel, other.tertiaryLabel),
      fill: l(fill, other.fill),
      accent: l(accent, other.accent),
    );
  }
}

extension PaletteX on BuildContext {
  Palette get palette => Theme.of(this).extension<Palette>()!;
}

/// Bouncy, glow-free scrolling everywhere (as on iOS).
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;
}

class AppTheme {
  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static TextTheme _textTheme(Color label) {
    TextStyle s(double size, FontWeight w, {double height = 1.3, double ls = 0}) => TextStyle(
      fontFamily: kFontFamily,
      fontFamilyFallback: kFontFallback,
      fontSize: size,
      fontWeight: w,
      height: height,
      letterSpacing: ls,
      color: label,
    );
    // Roughly the iOS Dynamic Type scale.
    return TextTheme(
      displayLarge: s(40, FontWeight.w700, height: 1.15),
      displayMedium: s(34, FontWeight.w700, height: 1.2),
      displaySmall: s(28, FontWeight.w700, height: 1.2),
      headlineLarge: s(28, FontWeight.w700),
      headlineMedium: s(24, FontWeight.w700),
      headlineSmall: s(22, FontWeight.w700),
      titleLarge: s(20, FontWeight.w600),
      titleMedium: s(17, FontWeight.w600),
      titleSmall: s(15, FontWeight.w600),
      bodyLarge: s(17, FontWeight.w400),
      bodyMedium: s(15, FontWeight.w400),
      bodySmall: s(13, FontWeight.w400),
      labelLarge: s(17, FontWeight.w600),
      labelMedium: s(13, FontWeight.w500),
      labelSmall: s(11, FontWeight.w500),
    );
  }

  static ThemeData _build(Brightness b) {
    final isLight = b == Brightness.light;
    final p = isLight ? Palette.light : Palette.dark;
    final scheme = ColorScheme.fromSeed(seedColor: p.accent, brightness: b).copyWith(
      primary: p.accent,
      onPrimary: Colors.white,
      error: AppColors.expense,
      surface: p.card,
      onSurface: p.label,
      onSurfaceVariant: p.secondaryLabel,
      outline: p.secondaryLabel,
      outlineVariant: p.separator,
      surfaceContainerLowest: p.groupedBg,
      surfaceContainerLow: p.card,
      surfaceContainer: p.card,
      surfaceContainerHigh: p.cardRaised,
      surfaceContainerHighest: isLight ? const Color(0xFFE5E5EA) : const Color(0xFF3A3A3C),
    );
    final text = _textTheme(p.label);
    const transitions = PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
        TargetPlatform.fuchsia: CupertinoPageTransitionsBuilder(),
      },
    );
    final radius12 = BorderRadius.circular(12);
    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      fontFamily: kFontFamily,
      fontFamilyFallback: kFontFallback,
      textTheme: text,
      extensions: [p],
      scaffoldBackgroundColor: p.groupedBg,
      canvasColor: p.groupedBg,
      dividerColor: p.separator,
      splashFactory: NoSplash.splashFactory,
      highlightColor: p.fill,
      hoverColor: p.fill.withValues(alpha: 0.06),
      pageTransitionsTheme: transitions,
      visualDensity: VisualDensity.standard,
      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: b,
        primaryColor: p.accent,
        scaffoldBackgroundColor: p.groupedBg,
        barBackgroundColor: p.groupedBg.withValues(alpha: 0.8),
        textTheme: CupertinoTextThemeData(
          primaryColor: p.accent,
          textStyle: text.bodyLarge,
          actionTextStyle: text.bodyLarge?.copyWith(color: p.accent),
          navTitleTextStyle: text.titleMedium,
          navLargeTitleTextStyle: text.displayMedium,
          navActionTextStyle: text.bodyLarge?.copyWith(color: p.accent),
          tabLabelTextStyle: text.labelSmall,
          pickerTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w400),
          dateTimePickerTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w400),
        ),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: p.groupedBg,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        foregroundColor: p.accent,
        iconTheme: IconThemeData(color: p.accent),
        actionsIconTheme: IconThemeData(color: p.accent),
        titleTextStyle: text.titleMedium,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: p.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: radius12),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.accent,
        titleTextStyle: text.bodyLarge,
        subtitleTextStyle: text.bodySmall?.copyWith(color: p.secondaryLabel),
        minVerticalPadding: 10,
      ),
      dividerTheme: DividerThemeData(color: p.separator, thickness: 0.5, space: 0.5),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.card,
        hintStyle: text.bodyLarge?.copyWith(color: p.tertiaryLabel),
        labelStyle: text.bodyLarge?.copyWith(color: p.secondaryLabel),
        floatingLabelStyle: text.bodyMedium?.copyWith(color: p.accent),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: radius12, borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: radius12, borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius12,
          borderSide: BorderSide(color: p.accent, width: 1.2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: radius12,
          borderSide: const BorderSide(color: AppColors.expense, width: 1.2),
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.accent,
        selectionColor: p.accent.withValues(alpha: 0.25),
        selectionHandleColor: p.accent,
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide.none,
        backgroundColor: p.fill,
        labelStyle: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.accent,
          textStyle: text.bodyLarge,
          overlayColor: Colors.transparent,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(foregroundColor: p.accent)),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.groupedBg,
        modalBackgroundColor: p.groupedBg,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: p.tertiaryLabel,
        dragHandleSize: const Size(36, 5),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(14))),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isLight ? const Color(0xF21C1C1E) : const Color(0xF22C2C2E),
        contentTextStyle: text.bodyMedium?.copyWith(color: Colors.white),
        actionTextColor: AppColors.accentDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 0,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.cardRaised,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.accent, linearTrackColor: p.fill),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.accent,
        foregroundColor: Colors.white,
        elevation: 2,
        highlightElevation: 2,
        shape: const StadiumBorder(),
      ),
    );
  }
}
