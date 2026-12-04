import 'package:flutter/material.dart';

/// Design tokens matching the ReelVault dark theme in `my_reels_home.html`.
@immutable
class ReelVaultTokens extends ThemeExtension<ReelVaultTokens> {
  const ReelVaultTokens({
    required this.accent,
    required this.onAccent,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.error,
    required this.onError,
    required this.background,
    required this.onBackground,
    required this.surface,
    required this.surfaceContainerLowest,
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.surfaceContainerHighest,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
    required this.divider,
    required this.frostedSurface,
  });

  final Color accent;
  final Color onAccent;
  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color secondary;
  final Color onSecondary;
  final Color secondaryContainer;
  final Color onSecondaryContainer;
  final Color error;
  final Color onError;
  final Color background;
  final Color onBackground;
  final Color surface;
  final Color surfaceContainerLowest;
  final Color surfaceContainerLow;
  final Color surfaceContainer;
  final Color surfaceContainerHigh;
  final Color surfaceContainerHighest;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color outline;
  final Color outlineVariant;
  final Color divider;
  final Color frostedSurface;

  static const ReelVaultTokens dark = ReelVaultTokens(
    accent: Color(0xFF38BDF8),
    onAccent: Color(0xFF001E2C),
    primary: Color(0xFF8ED5FF),
    onPrimary: Color(0xFF00354A),
    primaryContainer: Color(0xFF38BDF8),
    onPrimaryContainer: Color(0xFF004965),
    secondary: Color(0xFFA4CCE6),
    onSecondary: Color(0xFF023449),
    secondaryContainer: Color(0xFF214B61),
    onSecondaryContainer: Color(0xFF92BAD4),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    background: Color(0xFF0B0D10),
    onBackground: Color(0xFFF1F5F9),
    surface: Color(0xFF0B0D10),
    surfaceContainerLowest: Color(0xFF07090B),
    surfaceContainerLow: Color(0xFF0F1216),
    surfaceContainer: Color(0xFF12161C),
    surfaceContainerHigh: Color(0xFF1B2028),
    surfaceContainerHighest: Color(0xFF252B34),
    onSurface: Color(0xFFF1F5F9),
    onSurfaceVariant: Color(0xFF94A3B8),
    outline: Color(0xFF64748B),
    outlineVariant: Color(0xFF2A313C),
    // Tailwind `border-dark-outline-variant/40`
    divider: Color(0x662A313C),
    // Tailwind `bg-dark-surface/80`
    frostedSurface: Color(0xCC0B0D10),
  );

  // Spacing gutters matching `tailwind.config`
  static const double gutterXs = 4;
  static const double gutterSm = 8;
  static const double gutterMd = 12;
  static const double gutterLg = 16;
  static const double gutterXl = 24;
  static const double section = 32;
  static const double pageMargin = 16;

  // Radii matching `tailwind.config`
  static const double radiusSm = 6;
  static const double radiusDefault = 10;
  static const double radiusMd = 12;
  static const double radiusLg = 16;
  static const double radiusXl = 24;
  static const double radiusFull = 9999;

  // Mobile shell max width matching `max-w-[430px]`
  static const double shellMaxWidth = 430;

  @override
  ReelVaultTokens copyWith({
    Color? accent,
    Color? onAccent,
    Color? primary,
    Color? onPrimary,
    Color? primaryContainer,
    Color? onPrimaryContainer,
    Color? secondary,
    Color? onSecondary,
    Color? secondaryContainer,
    Color? onSecondaryContainer,
    Color? error,
    Color? onError,
    Color? background,
    Color? onBackground,
    Color? surface,
    Color? surfaceContainerLowest,
    Color? surfaceContainerLow,
    Color? surfaceContainer,
    Color? surfaceContainerHigh,
    Color? surfaceContainerHighest,
    Color? onSurface,
    Color? onSurfaceVariant,
    Color? outline,
    Color? outlineVariant,
    Color? divider,
    Color? frostedSurface,
  }) {
    return ReelVaultTokens(
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryContainer: primaryContainer ?? this.primaryContainer,
      onPrimaryContainer: onPrimaryContainer ?? this.onPrimaryContainer,
      secondary: secondary ?? this.secondary,
      onSecondary: onSecondary ?? this.onSecondary,
      secondaryContainer: secondaryContainer ?? this.secondaryContainer,
      onSecondaryContainer: onSecondaryContainer ?? this.onSecondaryContainer,
      error: error ?? this.error,
      onError: onError ?? this.onError,
      background: background ?? this.background,
      onBackground: onBackground ?? this.onBackground,
      surface: surface ?? this.surface,
      surfaceContainerLowest:
          surfaceContainerLowest ?? this.surfaceContainerLowest,
      surfaceContainerLow: surfaceContainerLow ?? this.surfaceContainerLow,
      surfaceContainer: surfaceContainer ?? this.surfaceContainer,
      surfaceContainerHigh: surfaceContainerHigh ?? this.surfaceContainerHigh,
      surfaceContainerHighest:
          surfaceContainerHighest ?? this.surfaceContainerHighest,
      onSurface: onSurface ?? this.onSurface,
      onSurfaceVariant: onSurfaceVariant ?? this.onSurfaceVariant,
      outline: outline ?? this.outline,
      outlineVariant: outlineVariant ?? this.outlineVariant,
      divider: divider ?? this.divider,
      frostedSurface: frostedSurface ?? this.frostedSurface,
    );
  }

  @override
  ReelVaultTokens lerp(ThemeExtension<ReelVaultTokens>? other, double t) {
    if (other is! ReelVaultTokens) return this;
    return ReelVaultTokens(
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      primaryContainer: Color.lerp(
        primaryContainer,
        other.primaryContainer,
        t,
      )!,
      onPrimaryContainer: Color.lerp(
        onPrimaryContainer,
        other.onPrimaryContainer,
        t,
      )!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      onSecondary: Color.lerp(onSecondary, other.onSecondary, t)!,
      secondaryContainer: Color.lerp(
        secondaryContainer,
        other.secondaryContainer,
        t,
      )!,
      onSecondaryContainer: Color.lerp(
        onSecondaryContainer,
        other.onSecondaryContainer,
        t,
      )!,
      error: Color.lerp(error, other.error, t)!,
      onError: Color.lerp(onError, other.onError, t)!,
      background: Color.lerp(background, other.background, t)!,
      onBackground: Color.lerp(onBackground, other.onBackground, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceContainerLowest: Color.lerp(
        surfaceContainerLowest,
        other.surfaceContainerLowest,
        t,
      )!,
      surfaceContainerLow: Color.lerp(
        surfaceContainerLow,
        other.surfaceContainerLow,
        t,
      )!,
      surfaceContainer: Color.lerp(
        surfaceContainer,
        other.surfaceContainer,
        t,
      )!,
      surfaceContainerHigh: Color.lerp(
        surfaceContainerHigh,
        other.surfaceContainerHigh,
        t,
      )!,
      surfaceContainerHighest: Color.lerp(
        surfaceContainerHighest,
        other.surfaceContainerHighest,
        t,
      )!,
      onSurface: Color.lerp(onSurface, other.onSurface, t)!,
      onSurfaceVariant: Color.lerp(
        onSurfaceVariant,
        other.onSurfaceVariant,
        t,
      )!,
      outline: Color.lerp(outline, other.outline, t)!,
      outlineVariant: Color.lerp(outlineVariant, other.outlineVariant, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      frostedSurface: Color.lerp(frostedSurface, other.frostedSurface, t)!,
    );
  }
}

/// Typography tokens matching `tailwind.config` fontSize/fontFamily specs.
abstract final class ReelVaultTypography {
  static const TextStyle headlineLg = TextStyle(
    fontFamily: 'Alatsi',
    fontSize: 28,
    height: 34 / 28,
    letterSpacing: -0.25,
    fontWeight: FontWeight.w400,
    color: Color(0xFFF1F5F9),
  );

  static const TextStyle headlineMd = TextStyle(
    fontFamily: 'Alatsi',
    fontSize: 22,
    height: 28 / 22,
    letterSpacing: -0.15,
    fontWeight: FontWeight.w400,
    color: Color(0xFFF1F5F9),
  );

  static const TextStyle titleLg = TextStyle(
    fontFamily: 'InstrumentSans',
    fontSize: 18,
    height: 24 / 18,
    letterSpacing: 0,
    fontWeight: FontWeight.w600,
    color: Color(0xFFF1F5F9),
  );

  static const TextStyle titleMd = TextStyle(
    fontFamily: 'InstrumentSans',
    fontSize: 15,
    height: 20 / 15,
    letterSpacing: 0,
    fontWeight: FontWeight.w600,
    color: Color(0xFFF1F5F9),
  );

  static const TextStyle bodyMd = TextStyle(
    fontFamily: 'InstrumentSans',
    fontSize: 14,
    height: 20 / 14,
    letterSpacing: 0.1,
    fontWeight: FontWeight.w400,
    color: Color(0xFFF1F5F9),
  );

  static const TextStyle labelLg = TextStyle(
    fontFamily: 'InstrumentSans',
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: 0.1,
    fontWeight: FontWeight.w600,
    color: Color(0xFFF1F5F9),
  );

  static const TextStyle labelMd = TextStyle(
    fontFamily: 'InstrumentSans',
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0.2,
    fontWeight: FontWeight.w500,
    color: Color(0xFF94A3B8),
  );

  static const TextStyle labelSm = TextStyle(
    fontFamily: 'InstrumentSans',
    fontSize: 11,
    height: 14 / 11,
    letterSpacing: 0.2,
    fontWeight: FontWeight.w500,
    color: Color(0xFF94A3B8),
  );

  static const TextStyle monoSm = TextStyle(
    fontFamily: 'SplineSansMono',
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0,
    fontWeight: FontWeight.w500,
    fontFeatures: [FontFeature.tabularFigures()],
    color: Color(0xFFF1F5F9),
  );
}

extension ReelVaultThemeContext on BuildContext {
  ReelVaultTokens get tokens =>
      Theme.of(this).extension<ReelVaultTokens>() ?? ReelVaultTokens.dark;
}
