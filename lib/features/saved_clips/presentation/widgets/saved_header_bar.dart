import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/core/navigation/app_nav.dart';
import 'package:my_reels/features/reels_feed/presentation/reels_feed_notifier.dart';
import 'package:my_reels/features/saved_clips/domain/saved_clips_models.dart';
import 'package:my_reels/features/saved_clips/presentation/saved_clips_notifier.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class SavedHeaderBar extends ConsumerWidget {
  const SavedHeaderBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final totalClipsLabel = ref.watch(
      savedClipsNotifierProvider.select((s) => s.totalClipsLabel),
    );
    final selectedFilter = ref.watch(
      savedClipsNotifierProvider.select((s) => s.selectedFilter),
    );

    return ColoredBox(
      color: tokens.surface,
      child: Padding(
        padding: const EdgeInsets.only(
          top: ReelVaultTokens.gutterLg,
          bottom: ReelVaultTokens.gutterMd,
        ),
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
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Saved',
                        style: ReelVaultTypography.headlineMd,
                      ),
                      const SizedBox(width: ReelVaultTokens.gutterSm),
                      Text(
                        totalClipsLabel,
                        style: ReelVaultTypography.monoSm.copyWith(
                          color: tokens.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  Semantics(
                    button: true,
                    label: 'Play All',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        ref
                            .read(reelsFeedNotifierProvider.notifier)
                            .openFolder(selectedFilter.reelsScope);
                        ref
                            .read(appNavTabProvider.notifier)
                            .selectTab(AppNavTab.reels);
                      },
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: tokens.accent,
                          borderRadius: BorderRadius.circular(
                            ReelVaultTokens.radiusFull,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: ReelVaultTokens.gutterMd,
                            vertical: ReelVaultTokens.gutterXs,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                MaterialSymbols.playArrow,
                                size: 16,
                                color: tokens.onAccent,
                              ),
                              const SizedBox(width: ReelVaultTokens.gutterXs),
                              Text(
                                'Play All',
                                style: ReelVaultTypography.labelMd.copyWith(
                                  color: tokens.onAccent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: ReelVaultTokens.gutterMd),
            const _SavedFilterPills(),
          ],
        ),
      ),
    );
  }
}

class _SavedFilterPills extends ConsumerWidget {
  const _SavedFilterPills();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedFilter = ref.watch(
      savedClipsNotifierProvider.select((s) => s.selectedFilter),
    );

    return SizedBox(
      height: 28,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: ReelVaultTokens.gutterLg,
        ),
        itemCount: SavedFilterMode.values.length,
        separatorBuilder: (_, _) =>
            const SizedBox(width: ReelVaultTokens.gutterSm),
        itemBuilder: (context, index) {
          final mode = SavedFilterMode.values[index];
          final isSelected = mode == selectedFilter;
          return _SavedFilterPillChip(
            mode: mode,
            isSelected: isSelected,
            onTap: () => ref
                .read(savedClipsNotifierProvider.notifier)
                .selectFilter(mode),
          );
        },
      ),
    );
  }
}

class _SavedFilterPillChip extends StatelessWidget {
  const _SavedFilterPillChip({
    required this.mode,
    required this.isSelected,
    required this.onTap,
  });

  final SavedFilterMode mode;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final Color textColor = isSelected ? tokens.surface : tokens.onSurface;
    final IconData? leadingIcon = switch (mode) {
      SavedFilterMode.all => null,
      SavedFilterMode.bookmarked => MaterialSymbols.bookmark,
      SavedFilterMode.liked => MaterialSymbols.favorite,
    };

    return Semantics(
      button: true,
      selected: isSelected,
      label: mode.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(
            horizontal: ReelVaultTokens.gutterMd,
            vertical: ReelVaultTokens.gutterXs,
          ),
          decoration: BoxDecoration(
            color: isSelected ? tokens.onSurface : tokens.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(ReelVaultTokens.radiusFull),
            border: isSelected
                ? null
                : Border.all(
                    color: tokens.outlineVariant.withValues(alpha: 0.5),
                    width: 1,
                  ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leadingIcon != null) ...[
                Icon(leadingIcon, size: 15, color: textColor),
                const SizedBox(width: ReelVaultTokens.gutterXs),
              ],
              Text(
                mode.label,
                style: ReelVaultTypography.labelMd.copyWith(color: textColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
