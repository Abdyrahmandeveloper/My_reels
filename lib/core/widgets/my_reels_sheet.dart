import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/core/widgets/pressable_scale.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

/// Shows a dark glassmorphic bottom sheet over a blurred scrim, matching the
/// interface mocks in `yapilmali arayuzler`.
Future<T?> showMyReelsSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool dismissible = true,
}) {
  return Navigator.of(context, rootNavigator: true).push<T>(
    _MyReelsSheetRoute<T>(builder: builder, dismissible: dismissible),
  );
}

/// A popup route (not a page route) so the reel behind a sheet keeps playing
/// and the route observer never treats the sheet as a new screen.
class _MyReelsSheetRoute<T> extends PopupRoute<T> {
  _MyReelsSheetRoute({required this.builder, required this.dismissible});

  final WidgetBuilder builder;
  final bool dismissible;

  @override
  Color? get barrierColor => Colors.transparent;

  @override
  bool get barrierDismissible => false;

  @override
  String get barrierLabel => 'Sheet';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 240);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 160);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return _SheetScaffold(
      dismissible: dismissible,
      child: Builder(builder: builder),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curve = CurvedAnimation(
      parent: animation,
      curve: const Cubic(0.2, 0, 0, 1),
      reverseCurve: const Cubic(0.3, 0, 1, 1),
    );
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(curve),
        child: child,
      ),
    );
  }
}

class _SheetScaffold extends StatelessWidget {
  const _SheetScaffold({required this.child, required this.dismissible});

  final Widget child;
  final bool dismissible;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: dismissible ? () => Navigator.of(context).maybePop() : null,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
              child: ColoredBox(color: tokens.surface.withValues(alpha: 0.65)),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: AnimatedPadding(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            padding: EdgeInsets.only(bottom: bottomInset),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: ReelVaultTokens.shellMaxWidth,
                    ),
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class MyReelsSheet extends StatelessWidget {
  const MyReelsSheet({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final availableHeight =
        MediaQuery.sizeOf(context).height -
        MediaQuery.viewInsetsOf(context).bottom -
        MediaQuery.paddingOf(context).top;

    return Material(
      type: MaterialType.transparency,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(ReelVaultTokens.radiusXl),
        ),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: tokens.surfaceContainer.withValues(alpha: 0.95),
              border: Border(
                top: BorderSide(
                  color: tokens.outlineVariant.withValues(alpha: 0.6),
                ),
                left: BorderSide(
                  color: tokens.outlineVariant.withValues(alpha: 0.6),
                ),
                right: BorderSide(
                  color: tokens.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: availableHeight * 0.92),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    ReelVaultTokens.gutterLg,
                    ReelVaultTokens.gutterMd,
                    ReelVaultTokens.gutterLg,
                    ReelVaultTokens.gutterXl,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var index = 0; index < children.length; index++) ...[
                        if (index > 0)
                          const SizedBox(height: ReelVaultTokens.gutterLg),
                        children[index],
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MyReelsSheetGrabber extends StatelessWidget {
  const MyReelsSheetGrabber({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: tokens.outline.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(ReelVaultTokens.radiusFull),
        ),
      ),
    );
  }
}

class MyReelsSheetHeader extends StatelessWidget {
  const MyReelsSheetHeader({
    super.key,
    required this.title,
    required this.onClose,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: ReelVaultTypography.headlineMd),
              if (subtitle != null) ...[
                const SizedBox(height: ReelVaultTokens.gutterXs),
                Text(
                  subtitle!,
                  style: ReelVaultTypography.bodyMd.copyWith(
                    color: tokens.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: ReelVaultTokens.gutterSm),
        SheetCloseButton(onTap: onClose),
      ],
    );
  }
}

class SheetCloseButton extends StatelessWidget {
  const SheetCloseButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return PressableScale(
      onTap: onTap,
      semanticLabel: 'Close',
      scale: 0.9,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: tokens.surfaceContainerHigh.withValues(alpha: 0.8),
          border: Border.all(
            color: tokens.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        child: Icon(
          MaterialSymbols.close,
          size: 18,
          color: tokens.onSurfaceVariant,
        ),
      ),
    );
  }
}

class SheetCurrentFileCard extends StatelessWidget {
  const SheetCurrentFileCard({
    super.key,
    required this.thumbnail,
    required this.title,
    required this.subtitle,
    this.thumbnailSize = 48,
  });

  final MediaImage thumbnail;
  final String title;
  final String subtitle;
  final double thumbnailSize;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      padding: const EdgeInsets.all(ReelVaultTokens.gutterMd),
      decoration: BoxDecoration(
        color: tokens.surfaceContainerHigh.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(ReelVaultTokens.radiusLg),
        border: Border.all(color: tokens.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(ReelVaultTokens.radiusMd),
            child: MediaThumbnail(
              image: thumbnail,
              width: thumbnailSize,
              height: thumbnailSize,
              fit: BoxFit.cover,
              decodeSize: 144,
            ),
          ),
          const SizedBox(width: ReelVaultTokens.gutterMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: ReelVaultTypography.monoSm.copyWith(
                    color: tokens.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  subtitle,
                  style: ReelVaultTypography.labelSm.copyWith(
                    color: tokens.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
