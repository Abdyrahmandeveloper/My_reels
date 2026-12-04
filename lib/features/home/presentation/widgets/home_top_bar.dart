import 'package:flutter/material.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class HomeTopBar extends StatelessWidget {
  const HomeTopBar({
    super.key,
    this.onTitleTap,
    this.onFavoritesTap,
    this.onFilterTap,
    this.onSettingsTap,
  });

  final VoidCallback? onTitleTap;
  final VoidCallback? onFavoritesTap;
  final VoidCallback? onFilterTap;
  final VoidCallback? onSettingsTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return ColoredBox(
      color: tokens.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          ReelVaultTokens.gutterLg,
          ReelVaultTokens.gutterLg,
          ReelVaultTokens.gutterLg,
          ReelVaultTokens.gutterSm,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _ScaleTapButton(
              semanticLabel: 'My Reels',
              onTap: onTitleTap,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('My Reels', style: ReelVaultTypography.headlineMd),
                  const SizedBox(width: ReelVaultTokens.gutterXs),
                  Icon(
                    MaterialSymbols.keyboardArrowDown,
                    size: 22,
                    color: tokens.onSurface,
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ScaleTapButton(
                  semanticLabel: 'Liked clips',
                  onTap: onFavoritesTap,
                  child: Icon(
                    MaterialSymbols.favorite,
                    size: 24,
                    color: tokens.onSurface,
                  ),
                ),
                const SizedBox(width: ReelVaultTokens.gutterLg),
                _ScaleTapButton(
                  semanticLabel: 'Sort and filter feed',
                  onTap: onFilterTap,
                  child: Icon(
                    MaterialSymbols.tune,
                    size: 24,
                    color: tokens.onSurface,
                  ),
                ),
                const SizedBox(width: ReelVaultTokens.gutterLg),
                _ScaleTapButton(
                  semanticLabel: 'Settings',
                  onTap: onSettingsTap,
                  child: Icon(
                    MaterialSymbols.settings,
                    size: 24,
                    color: tokens.onSurface,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ScaleTapButton extends StatefulWidget {
  const _ScaleTapButton({
    required this.semanticLabel,
    required this.child,
    this.onTap,
  });

  final String semanticLabel;
  final Widget child;
  final VoidCallback? onTap;

  @override
  State<_ScaleTapButton> createState() => _ScaleTapButtonState();
}

class _ScaleTapButtonState extends State<_ScaleTapButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.95 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}
