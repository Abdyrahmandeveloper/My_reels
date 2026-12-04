import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/core/navigation/app_nav.dart';
import 'package:my_reels/features/home/presentation/widgets/home_library_sheet.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/reels_feed/domain/reels_feed_models.dart';
import 'package:my_reels/features/reels_feed/presentation/reels_feed_notifier.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class ReelsTopHeader extends ConsumerWidget {
  const ReelsTopHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final activeFolderTitle = ref.watch(reelsScopeTitleProvider);
    final clipCount = ref.watch(reelsScopeCountProvider);

    return Padding(
      padding: const EdgeInsets.only(top: ReelVaultTokens.gutterXl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: ReelVaultTokens.gutterLg,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Semantics(
                    button: true,
                    label: '$activeFolderTitle folder switcher',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () =>
                          showHomeLibrarySheet(context, ref, forReels: true),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              activeFolderTitle,
                              style: ReelVaultTypography.headlineMd,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: ReelVaultTokens.gutterXs),
                          Text(
                            formatCount(clipCount),
                            style: ReelVaultTypography.monoSm.copyWith(
                              color: tokens.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: ReelVaultTokens.gutterXs),
                          Icon(
                            MaterialSymbols.keyboardArrowDown,
                            size: 24,
                            color: tokens.onSurface,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      button: true,
                      label: 'Search local videos',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => ref
                            .read(appNavTabProvider.notifier)
                            .selectTab(AppNavTab.search),
                        child: Icon(
                          MaterialSymbols.search,
                          size: 26,
                          color: tokens.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: ReelVaultTokens.gutterLg),
                    Semantics(
                      button: true,
                      label: 'Reshuffle feed',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () =>
                            ref.read(reelsFeedNotifierProvider.notifier).reshuffle(),
                        child: Icon(
                          MaterialSymbols.shuffle,
                          size: 26,
                          color: tokens.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: ReelVaultTokens.gutterMd),
          const _ReelsSortPills(),
        ],
      ),
    );
  }
}

class _ReelsSortPills extends ConsumerWidget {
  const _ReelsSortPills();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedMode = ref.watch(
      reelsFeedNotifierProvider.select((s) => s.sortMode),
    );

    return SizedBox(
      height: 28,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: ReelVaultTokens.gutterLg,
        ),
        itemCount: ReelsSortMode.values.length,
        separatorBuilder: (_, _) =>
            const SizedBox(width: ReelVaultTokens.gutterSm),
        itemBuilder: (context, index) {
          final mode = ReelsSortMode.values[index];
          final isSelected = mode == selectedMode;
          return _ReelsSortPillChip(
            mode: mode,
            isSelected: isSelected,
            onTap: () => ref
                .read(reelsFeedNotifierProvider.notifier)
                .selectSortMode(mode),
          );
        },
      ),
    );
  }
}

class _ReelsSortPillChip extends StatelessWidget {
  const _ReelsSortPillChip({
    required this.mode,
    required this.isSelected,
    required this.onTap,
  });

  final ReelsSortMode mode;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    final Widget content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ReelVaultTokens.gutterMd,
        vertical: ReelVaultTokens.gutterXs,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (mode == ReelsSortMode.shuffle) ...[
            Icon(
              MaterialSymbols.shuffle,
              size: 15,
              color: isSelected ? tokens.surface : tokens.onSurface,
            ),
            const SizedBox(width: ReelVaultTokens.gutterXs),
          ],
          Text(
            mode.label,
            style: ReelVaultTypography.labelMd.copyWith(
              color: isSelected ? tokens.surface : tokens.onSurface,
            ),
          ),
        ],
      ),
    );

    return Semantics(
      button: true,
      selected: isSelected,
      label: mode.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: isSelected
            ? DecoratedBox(
                decoration: BoxDecoration(
                  color: tokens.onSurface,
                  borderRadius: BorderRadius.circular(
                    ReelVaultTokens.radiusFull,
                  ),
                ),
                child: content,
              )
            : RepaintBoundary(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                    ReelVaultTokens.radiusFull,
                  ),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: tokens.surface.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(
                          ReelVaultTokens.radiusFull,
                        ),
                        border: Border.all(
                          color: tokens.onSurface.withValues(alpha: 0.25),
                          width: 1,
                        ),
                      ),
                      child: content,
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
