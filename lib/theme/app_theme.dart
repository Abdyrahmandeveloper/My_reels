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
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _FadeSlidePageTransitionsBuilder(),
          TargetPlatform.iOS: _FadeSlidePageTransitionsBuilder(),
          TargetPlatform.macOS: _FadeSlidePageTransitionsBuilder(),
          TargetPlatform.linux: _FadeSlidePageTransitionsBuilder(),
          TargetPlatform.windows: _FadeSlidePageTransitionsBuilder(),
          TargetPlatform.fuchsia: _FadeSlidePageTransitionsBuilder(),
        },
      ),
      extensions: const [tokens],
    );
  }
}

/// Fades and lifts a pushed route into place, so full-screen screens
/// (activity, settings, story, landscape) share one motion language.
class _FadeSlidePageTransitionsBuilder extends PageTransitionsBuilder {
  const _FadeSlidePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.035),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
