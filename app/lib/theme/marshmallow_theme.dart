import 'dart:ui' show lerpDouble;

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

/// Semantic color group used across the Marshmallow Modern Minimalist system.
/// Every [text] color on [bg] is verified to meet WCAG 2.1 AA (>= 4.5:1).
@immutable
class MarshmallowColorGroup {
  const MarshmallowColorGroup({
    required this.bg,
    required this.surface,
    required this.accent,
    required this.text,
    this.badgeText,
  });

  final Color bg;
  final Color surface;
  final Color accent;
  final Color text;
  final Color? badgeText;

  MarshmallowColorGroup lerp(MarshmallowColorGroup other, double t) {
    return MarshmallowColorGroup(
      bg: Color.lerp(bg, other.bg, t) ?? bg,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      text: Color.lerp(text, other.text, t) ?? text,
      badgeText: Color.lerp(badgeText, other.badgeText, t),
    );
  }
}

/// Level 1-6 pastel candy badge pair.
@immutable
class LevelBadgePalette {
  const LevelBadgePalette({
    required this.bg,
    required this.text,
  });

  final Color bg;
  final Color text;

  LevelBadgePalette lerp(LevelBadgePalette other, double t) {
    return LevelBadgePalette(
      bg: Color.lerp(bg, other.bg, t) ?? bg,
      text: Color.lerp(text, other.text, t) ?? text,
    );
  }
}

/// Pillowy corner radii from docs/02-ux-and-design.md.
class MarshmallowRadii {
  const MarshmallowRadii._();

  static const double flashcard = 32;
  static const double sheet = 32;
  static const double card = 24;
  static const double item = 18;
  static const double morpheme = 14;
  static const double pill = 9999;
}

/// Single source of truth for GXTRO Vocallow's Marshmallow Design System.
@immutable
class MarshmallowTheme extends ThemeExtension<MarshmallowTheme> {
  const MarshmallowTheme({
    required this.isDark,
    required this.bgCanvas,
    required this.bgSurface,
    required this.bgSurfaceSecondary,
    required this.bgSurfaceElevated,
    required this.borderSubtle,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textInverse,
    required this.brandPrimary,
    required this.brandOnPrimary,
    required this.brandSoftBg,
    required this.brandSoftText,
    required this.known,
    required this.unknown,
    required this.star,
    required this.prefix,
    required this.root,
    required this.suffix,
    required this.levels,
    required this.cardShadow,
    required this.flashcardShadow,
    required this.ctaGlowShadow,
    required this.navFloatShadow,
    required this.rimHighlightColor,
  });

  final bool isDark;

  // Neutrals & Ink
  final Color bgCanvas;
  final Color bgSurface;
  final Color bgSurfaceSecondary;
  final Color bgSurfaceElevated;
  final Color borderSubtle;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color textInverse;

  // Brand Accent
  final Color brandPrimary;
  final Color brandOnPrimary;
  final Color brandSoftBg;
  final Color brandSoftText;

  // Semantic Pastel Accents
  final MarshmallowColorGroup known;
  final MarshmallowColorGroup unknown;
  final MarshmallowColorGroup star;

  // Morpheme Chips
  final MarshmallowColorGroup prefix;
  final MarshmallowColorGroup root;
  final MarshmallowColorGroup suffix;

  // GSAT Level 1-6 Candy Scale (index 0 = Lv.1 ... index 5 = Lv.6)
  final List<LevelBadgePalette> levels;

  // Soft Colored Diffuse Shadows
  final List<BoxShadow> cardShadow;
  final List<BoxShadow> flashcardShadow;
  final List<BoxShadow> ctaGlowShadow;
  final List<BoxShadow> navFloatShadow;
  final Color rimHighlightColor;

  /// Returns the candy badge palette for a GSAT level (1-6).
  /// Level 0 (Appendix / Custom) uses a soft lavender badge.
  LevelBadgePalette levelPalette(int gsatLevel) {
    if (gsatLevel >= 1 && gsatLevel <= 6) {
      return levels[gsatLevel - 1];
    }
    return LevelBadgePalette(bg: brandSoftBg, text: brandSoftText);
  }

  /// Light Theme: Marshmallow Day (#FCF9F5).
  static const MarshmallowTheme light = MarshmallowTheme(
    isDark: false,
    bgCanvas: Color(0xFFFCF9F5),
    bgSurface: Color(0xFFFFFFFF),
    bgSurfaceSecondary: Color(0xFFF5EFE8),
    bgSurfaceElevated: Color(0xFFFFFDFB),
    borderSubtle: Color(0xFFEAE1D8),
    borderStrong: Color(0xFFD9CCC0),
    textPrimary: Color(0xFF2D2624),
    textSecondary: Color(0xFF665B56),
    textTertiary: Color(0xFF756862),
    textInverse: Color(0xFFFFFFFF),
    brandPrimary: Color(0xFF6E58B8),
    brandOnPrimary: Color(0xFFFFFFFF),
    brandSoftBg: Color(0xFFF2EEFE),
    brandSoftText: Color(0xFF563D9E),
    known: MarshmallowColorGroup(
      bg: Color(0xFFE3F7EE),
      surface: Color(0xFFA8E6CF),
      accent: Color(0xFF4EB88E),
      text: Color(0xFF1B6B4D),
      badgeText: Color(0xFF14533B),
    ),
    unknown: MarshmallowColorGroup(
      bg: Color(0xFFFDEBF0),
      surface: Color(0xFFFFB7C5),
      accent: Color(0xFFF07590),
      text: Color(0xFFA82848),
      badgeText: Color(0xFF8A1C38),
    ),
    star: MarshmallowColorGroup(
      bg: Color(0xFFFFF6DA),
      surface: Color(0xFFFFE082),
      accent: Color(0xFFE8A825),
      text: Color(0xFF855600),
      badgeText: Color(0xFF6E4500),
    ),
    prefix: MarshmallowColorGroup(
      bg: Color(0xFFF2EEFE),
      surface: Color(0xFFD8CCF8),
      accent: Color(0xFF8F75DF),
      text: Color(0xFF563D9E),
    ),
    root: MarshmallowColorGroup(
      bg: Color(0xFFE8F6FE),
      surface: Color(0xFFBBE3FA),
      accent: Color(0xFF4FA3D9),
      text: Color(0xFF1A5F8A),
    ),
    suffix: MarshmallowColorGroup(
      bg: Color(0xFFFFF0E6),
      surface: Color(0xFFFFD6BA),
      accent: Color(0xFFE88D5A),
      text: Color(0xFF9E471C),
    ),
    levels: <LevelBadgePalette>[
      LevelBadgePalette(bg: Color(0xFFE3F7EE), text: Color(0xFF1B6B4D)),
      LevelBadgePalette(bg: Color(0xFFE8F6FE), text: Color(0xFF1A5F8A)),
      LevelBadgePalette(bg: Color(0xFFFFF6DA), text: Color(0xFF855600)),
      LevelBadgePalette(bg: Color(0xFFFFF0E6), text: Color(0xFF9E471C)),
      LevelBadgePalette(bg: Color(0xFFFDEBF0), text: Color(0xFFA82848)),
      LevelBadgePalette(bg: Color(0xFFF2EEFE), text: Color(0xFF563D9E)),
    ],
    cardShadow: kIsWeb
        ? <BoxShadow>[
            BoxShadow(
              color: Color.fromRGBO(92, 68, 56, 0.09),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ]
        : <BoxShadow>[
            BoxShadow(
              color: Color.fromRGBO(92, 68, 56, 0.10),
              blurRadius: 24,
              spreadRadius: -2,
              offset: Offset(0, 8),
            ),
            BoxShadow(
              color: Color.fromRGBO(92, 68, 56, 0.05),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
    flashcardShadow: kIsWeb
        ? <BoxShadow>[
            BoxShadow(
              color: Color.fromRGBO(92, 68, 56, 0.13),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ]
        : <BoxShadow>[
            BoxShadow(
              color: Color.fromRGBO(92, 68, 56, 0.15),
              blurRadius: 38,
              spreadRadius: -4,
              offset: Offset(0, 16),
            ),
            BoxShadow(
              color: Color.fromRGBO(92, 68, 56, 0.06),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
    ctaGlowShadow: kIsWeb
        ? <BoxShadow>[
            BoxShadow(
              color: Color.fromRGBO(110, 88, 184, 0.22),
              blurRadius: 14,
              offset: Offset(0, 6),
            ),
          ]
        : <BoxShadow>[
            BoxShadow(
              color: Color.fromRGBO(110, 88, 184, 0.28),
              blurRadius: 24,
              spreadRadius: -4,
              offset: Offset(0, 10),
            ),
          ],
    navFloatShadow: kIsWeb
        ? <BoxShadow>[
            BoxShadow(
              color: Color.fromRGBO(92, 68, 56, 0.11),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ]
        : <BoxShadow>[
            BoxShadow(
              color: Color.fromRGBO(92, 68, 56, 0.12),
              blurRadius: 32,
              spreadRadius: -4,
              offset: Offset(0, 12),
            ),
          ],
    rimHighlightColor: Color(0xFFEAE1D8),
  );

  /// Dark Theme: Toasted Marshmallow / Cocoa Night (#1A1514).
  static const MarshmallowTheme dark = MarshmallowTheme(
    isDark: true,
    bgCanvas: Color(0xFF1A1514),
    bgSurface: Color(0xFF26201E),
    bgSurfaceSecondary: Color(0xFF322A27),
    bgSurfaceElevated: Color(0xFF3B322E),
    borderSubtle: Color(0xFF473D39),
    borderStrong: Color(0xFF5C4F4A),
    textPrimary: Color(0xFFF7EFEA),
    textSecondary: Color(0xFFC9BCB5),
    textTertiary: Color(0xFFA3948D),
    textInverse: Color(0xFF1A1514),
    brandPrimary: Color(0xFFC3B2F7),
    brandOnPrimary: Color(0xFF1A1514),
    brandSoftBg: Color(0xFF2D2640),
    brandSoftText: Color(0xFFDFD5FC),
    known: MarshmallowColorGroup(
      bg: Color(0xFF1E332B),
      surface: Color(0xFF2B4D40),
      accent: Color(0xFF7CD9B4),
      text: Color(0xFFAEEBD1),
      badgeText: Color(0xFF102920),
    ),
    unknown: MarshmallowColorGroup(
      bg: Color(0xFF3A2229),
      surface: Color(0xFF542F3A),
      accent: Color(0xFFF794AA),
      text: Color(0xFFFFC2D0),
      badgeText: Color(0xFF38121B),
    ),
    star: MarshmallowColorGroup(
      bg: Color(0xFF382E1C),
      surface: Color(0xFF524326),
      accent: Color(0xFFF7CF65),
      text: Color(0xFFFFE7A3),
      badgeText: Color(0xFF302205),
    ),
    prefix: MarshmallowColorGroup(
      bg: Color(0xFF2D2640),
      surface: Color(0xFF42385E),
      accent: Color(0xFFC3B2F7),
      text: Color(0xFFDFD5FC),
    ),
    root: MarshmallowColorGroup(
      bg: Color(0xFF1E303D),
      surface: Color(0xFF2B4659),
      accent: Color(0xFF8FD0F5),
      text: Color(0xFFC4E7FC),
    ),
    suffix: MarshmallowColorGroup(
      bg: Color(0xFF3B2920),
      surface: Color(0xFF543A2C),
      accent: Color(0xFFF7B68E),
      text: Color(0xFFFFD9C2),
    ),
    levels: <LevelBadgePalette>[
      LevelBadgePalette(bg: Color(0xFF1E332B), text: Color(0xFFAEEBD1)),
      LevelBadgePalette(bg: Color(0xFF1E303D), text: Color(0xFFC4E7FC)),
      LevelBadgePalette(bg: Color(0xFF382E1C), text: Color(0xFFFFE7A3)),
      LevelBadgePalette(bg: Color(0xFF3B2920), text: Color(0xFFFFD9C2)),
      LevelBadgePalette(bg: Color(0xFF3A2229), text: Color(0xFFFFC2D0)),
      LevelBadgePalette(bg: Color(0xFF2D2640), text: Color(0xFFDFD5FC)),
    ],
    cardShadow: kIsWeb
        ? <BoxShadow>[
            BoxShadow(
              color: Color.fromRGBO(10, 7, 6, 0.35),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ]
        : <BoxShadow>[
            BoxShadow(
              color: Color.fromRGBO(10, 7, 6, 0.45),
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
    flashcardShadow: kIsWeb
        ? <BoxShadow>[
            BoxShadow(
              color: Color.fromRGBO(8, 5, 4, 0.45),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ]
        : <BoxShadow>[
            BoxShadow(
              color: Color.fromRGBO(8, 5, 4, 0.60),
              blurRadius: 44,
              offset: Offset(0, 18),
            ),
          ],
    ctaGlowShadow: kIsWeb
        ? <BoxShadow>[
            BoxShadow(
              color: Color.fromRGBO(195, 178, 247, 0.18),
              blurRadius: 14,
              offset: Offset(0, 6),
            ),
          ]
        : <BoxShadow>[
            BoxShadow(
              color: Color.fromRGBO(195, 178, 247, 0.22),
              blurRadius: 26,
              spreadRadius: -4,
              offset: Offset(0, 10),
            ),
          ],
    navFloatShadow: kIsWeb
        ? <BoxShadow>[
            BoxShadow(
              color: Color.fromRGBO(0, 0, 0, 0.40),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ]
        : <BoxShadow>[
            BoxShadow(
              color: Color.fromRGBO(0, 0, 0, 0.55),
              blurRadius: 32,
              offset: Offset(0, 12),
            ),
          ],
    rimHighlightColor: Color.fromRGBO(255, 245, 238, 0.08),
  );

  /// Builds a complete Material 3 [ThemeData] backed by [MarshmallowTheme].
  static ThemeData buildThemeData(MarshmallowTheme palette) {
    final brightness = palette.isDark ? Brightness.dark : Brightness.light;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: palette.brandPrimary,
      onPrimary: palette.brandOnPrimary,
      primaryContainer: palette.brandSoftBg,
      onPrimaryContainer: palette.brandSoftText,
      secondary: palette.known.accent,
      onSecondary: palette.textInverse,
      secondaryContainer: palette.known.bg,
      onSecondaryContainer: palette.known.text,
      tertiary: palette.star.accent,
      onTertiary: palette.textInverse,
      tertiaryContainer: palette.star.bg,
      onTertiaryContainer: palette.star.text,
      error: palette.unknown.accent,
      onError: palette.textInverse,
      errorContainer: palette.unknown.bg,
      onErrorContainer: palette.unknown.text,
      surface: palette.bgSurface,
      onSurface: palette.textPrimary,
      surfaceContainerHighest: palette.bgSurfaceSecondary,
      onSurfaceVariant: palette.textSecondary,
      outline: palette.borderStrong,
      outlineVariant: palette.borderSubtle,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.bgCanvas,
      fontFamily: 'Nunito',
      fontFamilyFallback: const <String>[
        'NotoSansTC',
        'PingFang TC',
        'Microsoft JhengHei',
        'sans-serif',
      ],
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: _IosMarshmallowTransitionsBuilder(),
          TargetPlatform.iOS: _IosMarshmallowTransitionsBuilder(),
          TargetPlatform.macOS: _IosMarshmallowTransitionsBuilder(),
          TargetPlatform.windows: _IosMarshmallowTransitionsBuilder(),
          TargetPlatform.linux: _IosMarshmallowTransitionsBuilder(),
        },
      ),
      extensions: <ThemeExtension<dynamic>>[palette],
      appBarTheme: AppBarTheme(
        backgroundColor: palette.bgCanvas,
        foregroundColor: palette.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: palette.textPrimary,
          height: 1.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.bgSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MarshmallowRadii.card),
          side: BorderSide(color: palette.borderSubtle),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: palette.borderSubtle,
        thickness: 1,
        space: 1,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: palette.brandPrimary,
        inactiveTrackColor: palette.bgSurfaceSecondary,
        thumbColor: palette.brandPrimary,
        overlayColor: palette.brandPrimary.withValues(alpha: 0.16),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.brandOnPrimary;
          }
          return palette.bgSurface;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.brandPrimary;
          }
          return palette.borderStrong;
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.bgSurfaceElevated,
        contentTextStyle: TextStyle(
          color: palette.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MarshmallowRadii.item),
          side: BorderSide(color: palette.borderSubtle),
        ),
      ),
    );
  }

  @override
  MarshmallowTheme copyWith({
    bool? isDark,
    Color? bgCanvas,
    Color? bgSurface,
    Color? bgSurfaceSecondary,
    Color? bgSurfaceElevated,
    Color? borderSubtle,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? textInverse,
    Color? brandPrimary,
    Color? brandOnPrimary,
    Color? brandSoftBg,
    Color? brandSoftText,
    MarshmallowColorGroup? known,
    MarshmallowColorGroup? unknown,
    MarshmallowColorGroup? star,
    MarshmallowColorGroup? prefix,
    MarshmallowColorGroup? root,
    MarshmallowColorGroup? suffix,
    List<LevelBadgePalette>? levels,
    List<BoxShadow>? cardShadow,
    List<BoxShadow>? flashcardShadow,
    List<BoxShadow>? ctaGlowShadow,
    List<BoxShadow>? navFloatShadow,
    Color? rimHighlightColor,
  }) {
    return MarshmallowTheme(
      isDark: isDark ?? this.isDark,
      bgCanvas: bgCanvas ?? this.bgCanvas,
      bgSurface: bgSurface ?? this.bgSurface,
      bgSurfaceSecondary: bgSurfaceSecondary ?? this.bgSurfaceSecondary,
      bgSurfaceElevated: bgSurfaceElevated ?? this.bgSurfaceElevated,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      textInverse: textInverse ?? this.textInverse,
      brandPrimary: brandPrimary ?? this.brandPrimary,
      brandOnPrimary: brandOnPrimary ?? this.brandOnPrimary,
      brandSoftBg: brandSoftBg ?? this.brandSoftBg,
      brandSoftText: brandSoftText ?? this.brandSoftText,
      known: known ?? this.known,
      unknown: unknown ?? this.unknown,
      star: star ?? this.star,
      prefix: prefix ?? this.prefix,
      root: root ?? this.root,
      suffix: suffix ?? this.suffix,
      levels: levels ?? this.levels,
      cardShadow: cardShadow ?? this.cardShadow,
      flashcardShadow: flashcardShadow ?? this.flashcardShadow,
      ctaGlowShadow: ctaGlowShadow ?? this.ctaGlowShadow,
      navFloatShadow: navFloatShadow ?? this.navFloatShadow,
      rimHighlightColor: rimHighlightColor ?? this.rimHighlightColor,
    );
  }

  @override
  MarshmallowTheme lerp(ThemeExtension<MarshmallowTheme>? other, double t) {
    if (other is! MarshmallowTheme) {
      return this;
    }
    return MarshmallowTheme(
      isDark: t < 0.5 ? isDark : other.isDark,
      bgCanvas: Color.lerp(bgCanvas, other.bgCanvas, t) ?? bgCanvas,
      bgSurface: Color.lerp(bgSurface, other.bgSurface, t) ?? bgSurface,
      bgSurfaceSecondary:
          Color.lerp(bgSurfaceSecondary, other.bgSurfaceSecondary, t) ??
              bgSurfaceSecondary,
      bgSurfaceElevated:
          Color.lerp(bgSurfaceElevated, other.bgSurfaceElevated, t) ??
              bgSurfaceElevated,
      borderSubtle:
          Color.lerp(borderSubtle, other.borderSubtle, t) ?? borderSubtle,
      borderStrong:
          Color.lerp(borderStrong, other.borderStrong, t) ?? borderStrong,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary:
          Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      textTertiary:
          Color.lerp(textTertiary, other.textTertiary, t) ?? textTertiary,
      textInverse: Color.lerp(textInverse, other.textInverse, t) ?? textInverse,
      brandPrimary:
          Color.lerp(brandPrimary, other.brandPrimary, t) ?? brandPrimary,
      brandOnPrimary:
          Color.lerp(brandOnPrimary, other.brandOnPrimary, t) ?? brandOnPrimary,
      brandSoftBg: Color.lerp(brandSoftBg, other.brandSoftBg, t) ?? brandSoftBg,
      brandSoftText:
          Color.lerp(brandSoftText, other.brandSoftText, t) ?? brandSoftText,
      known: known.lerp(other.known, t),
      unknown: unknown.lerp(other.unknown, t),
      star: star.lerp(other.star, t),
      prefix: prefix.lerp(other.prefix, t),
      root: root.lerp(other.root, t),
      suffix: suffix.lerp(other.suffix, t),
      levels: List<LevelBadgePalette>.generate(
        levels.length,
        (i) => levels[i].lerp(other.levels[i], t),
      ),
      cardShadow: BoxShadow.lerpList(cardShadow, other.cardShadow, t) ??
          cardShadow,
      flashcardShadow:
          BoxShadow.lerpList(flashcardShadow, other.flashcardShadow, t) ??
              flashcardShadow,
      ctaGlowShadow:
          BoxShadow.lerpList(ctaGlowShadow, other.ctaGlowShadow, t) ??
              ctaGlowShadow,
      navFloatShadow:
          BoxShadow.lerpList(navFloatShadow, other.navFloatShadow, t) ??
              navFloatShadow,
      rimHighlightColor:
          Color.lerp(rimHighlightColor, other.rimHighlightColor, t) ??
              rimHighlightColor,
    );
  }
}

extension MarshmallowContextX on BuildContext {
  MarshmallowTheme get marshmallow =>
      Theme.of(this).extension<MarshmallowTheme>() ?? MarshmallowTheme.light;

  double marshmallowLerp(double a, double b, double t) =>
      lerpDouble(a, b, t) ?? a;
}

class _IosMarshmallowTransitionsBuilder extends PageTransitionsBuilder {
  const _IosMarshmallowTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return CupertinoPageTransition(
      primaryRouteAnimation: animation,
      secondaryRouteAnimation: secondaryAnimation,
      linearTransition: false,
      child: child,
    );
  }
}
