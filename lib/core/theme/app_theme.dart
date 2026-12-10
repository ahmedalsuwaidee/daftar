import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder, CupertinoTextThemeData, CupertinoThemeData;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:material_ui/material_ui.dart';

import '../motion/motion.dart';

/// Fonts the user can pick in Settings (all bundled, Arabic + Latin).
enum AppFont {
  readex('Readex', 'Readex Pro'),
  cairo('Cairo', 'Cairo'),
  tajawal('Tajawal', 'Tajawal'),
  plex('Plex', 'IBM Plex');

  const AppFont(this.family, this.label);
  final String family;
  final String label;

  static AppFont fromName(String? n) => values.firstWhere((f) => f.name == n, orElse: () => plex);
}

/// On the web, the emoji subset is a fallback because previews cannot reach
/// a font CDN.
const kFontFallback = kIsWeb ? ['AppSans', 'AppEmoji'] : <String>[];

/// Live background blur is cheap on iOS (Metal) but costly on many Android
/// phones, so translucent bars are only blurred on Apple platforms.
bool get kUseBlur =>
    !kIsWeb && (defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.macOS);

/// Brand and semantic colors: calm green, with blue for dollars and gold
/// for the savings box.
class AppColors {
  static const accent = Color(0xFF0F8A63);
  static const accentDark = Color(0xFF3CC48F);
  static const income = Color(0xFF0F8A63);
  static const expense = Color(0xFFE5484D);
  static const savings = Color(0xFFA35F0A);
  static const usd = Color(0xFF2F64C8);
  static const warning = Color(0xFFE09B12);
  static const invest = Color(0xFF7C5CD6);
  static const teal = Color(0xFF14A39A);
  static const pink = Color(0xFFDB4F8E);

  /// Light red behind warnings (e.g. a balance going below zero).
  static const dangerSoft = Color(0x1FE5484D);

  /// Balance card gradient (deep green → green).
  static const heroGradient = [Color(0xFF0B6E4F), Color(0xFF12A273)];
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
    groupedBg: Color(0xFFF2F3F5),
    card: Color(0xFFFFFFFF),
    cardRaised: Color(0xFFFFFFFF),
    separator: Color(0xFFE3E6EA),
    label: Color(0xFF14181F),
    secondaryLabel: Color(0xFF6B7280),
    tertiaryLabel: Color(0xFFA3AAB5),
    fill: Color(0x0F14181F),
    accent: AppColors.accent,
  );

  static const dark = Palette(
    groupedBg: Color(0xFF0E1211),
    card: Color(0xFF171C1B),
    cardRaised: Color(0xFF202625),
    separator: Color(0xFF29302E),
    label: Color(0xFFF1F4F3),
    secondaryLabel: Color(0xFF9AA4A1),
    tertiaryLabel: Color(0xFF5E6866),
    fill: Color(0x1AFFFFFF),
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
  static ThemeData light([AppFont font = AppFont.plex]) => _build(Brightness.light, font);
  static ThemeData dark([AppFont font = AppFont.plex]) => _build(Brightness.dark, font);

  static TextTheme _textTheme(Color label, String family) {
    TextStyle s(double size, FontWeight w, {double height = 1.35, double ls = 0}) => TextStyle(
      fontFamily: family,
      fontFamilyFallback: kFontFallback,
      fontSize: size,
      fontWeight: w,
      height: height,
      letterSpacing: ls,
      color: label,
      // Digits keep the same width, so amounts don't jitter while counting.
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    // Roughly the iOS Dynamic Type scale.
    return TextTheme(
      displayLarge: s(38, FontWeight.w700, height: 1.15),
      displayMedium: s(31, FontWeight.w700, height: 1.2),
      displaySmall: s(26, FontWeight.w700, height: 1.2),
      headlineLarge: s(26, FontWeight.w700),
      headlineMedium: s(23, FontWeight.w700),
      headlineSmall: s(20, FontWeight.w700),
      titleLarge: s(18, FontWeight.w600),
      titleMedium: s(16, FontWeight.w600),
      titleSmall: s(14, FontWeight.w600),
      bodyLarge: s(15.5, FontWeight.w400),
      bodyMedium: s(14, FontWeight.w400),
      bodySmall: s(12.5, FontWeight.w400),
      labelLarge: s(16, FontWeight.w600),
      labelMedium: s(12.5, FontWeight.w500),
      labelSmall: s(10.5, FontWeight.w500),
    );
  }

  static ThemeData _build(Brightness b, AppFont font) {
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
    final text = _textTheme(p.label, font.family);
    const transitions = PageTransitionsTheme(
      builders: {
        // New screens rise 10px while fading in. iPhone keeps its native
        // slide so the edge swipe back still works.
        TargetPlatform.android: FadeUpPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.linux: FadeUpPageTransitionsBuilder(),
        TargetPlatform.macOS: FadeUpPageTransitionsBuilder(),
        TargetPlatform.windows: FadeUpPageTransitionsBuilder(),
        TargetPlatform.fuchsia: FadeUpPageTransitionsBuilder(),
      },
    );
    final radius12 = BorderRadius.circular(14);
    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      fontFamily: font.family,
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
        barBackgroundColor: kUseBlur ? p.groupedBg.withValues(alpha: 0.8) : p.groupedBg,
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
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
        border: OutlineInputBorder(
          borderRadius: radius12,
          borderSide: BorderSide(color: p.separator),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius12,
          borderSide: BorderSide(color: p.separator),
        ),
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
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.accent,
          textStyle: text.bodyLarge,
          minimumSize: const Size(48, 48),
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
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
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
