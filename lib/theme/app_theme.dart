import 'package:flutter/material.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

abstract final class AppTheme {
  static ThemeData dark() {
    const tokens = ReelVaultTokens.dark;

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'InstrumentSans',
      scaffoldBackgroundColor: tokens.surface,
      canvasColor: tokens.surface,
      colorScheme: ColorScheme(
        brightness: Brightness.dark,
        primary: tokens.primary,
        onPrimary: tokens.onPrimary,
        primaryContainer: tokens.primaryContainer,
        onPrimaryContainer: tokens.onPrimaryContainer,
        secondary: tokens.secondary,
        onSecondary: tokens.onSecondary,
        secondaryContainer: tokens.secondaryContainer,
        onSecondaryContainer: tokens.onSecondaryContainer,
        error: tokens.error,
        onError: tokens.onError,
        surface: tokens.surface,
        onSurface: tokens.onSurface,
        onSurfaceVariant: tokens.onSurfaceVariant,
        outline: tokens.outline,
        outlineVariant: tokens.outlineVariant,
        surfaceContainerLowest: tokens.surfaceContainerLowest,
        surfaceContainerLow: tokens.surfaceContainerLow,
        surfaceContainer: tokens.surfaceContainer,
        surfaceContainerHigh: tokens.surfaceContainerHigh,
        surfaceContainerHighest: tokens.surfaceContainerHighest,
      ),
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      extensions: const [tokens],
    );
  }
}
