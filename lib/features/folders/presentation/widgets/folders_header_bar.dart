import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/features/folders/domain/folders_models.dart';
import 'package:my_reels/features/folders/presentation/folders_notifier.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class FoldersHeaderBar extends ConsumerWidget {
  const FoldersHeaderBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final totalClipsLabel =
        ref.watch(foldersNotifierProvider.select((s) => s.totalClipsLabel));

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
                        'Folders',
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
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        button: true,
                        label: 'Toggle grid or list view',
                        child: Icon(
                          MaterialSymbols.gridView,
                          size: 24,
                          color: tokens.onSurface,
                        ),
                      ),
                      const SizedBox(width: ReelVaultTokens.gutterLg),
                      Semantics(
                        button: true,
                        label: 'Sort folders',
                        child: Icon(
                          MaterialSymbols.swapVert,
                          size: 24,
                          color: tokens.onSurface,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: ReelVaultTokens.gutterMd),
            const _FolderFilterPills(),
          ],
        ),
      ),
    );
  }
}

class _FolderFilterPills extends ConsumerWidget {
  const _FolderFilterPills();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedFilter =
        ref.watch(foldersNotifierProvider.select((s) => s.selectedFilter));

    return SizedBox(
      height: 28,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: ReelVaultTokens.gutterLg,
        ),
        itemCount: FolderFilterMode.values.length,
        separatorBuilder: (_, _) =>
            const SizedBox(width: ReelVaultTokens.gutterSm),
        itemBuilder: (context, index) {
          final mode = FolderFilterMode.values[index];
          final isSelected = mode == selectedFilter;
          return _FolderFilterPillChip(
            label: mode.label,
            isSelected: isSelected,
            onTap: () => ref
                .read(foldersNotifierProvider.notifier)
                .selectFilter(mode),
          );
        },
      ),
    );
  }
}

class _FolderFilterPillChip extends StatelessWidget {
  const _FolderFilterPillChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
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
            color: isSelected
                ? tokens.onSurface
                : tokens.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(ReelVaultTokens.radiusFull),
            border: isSelected
                ? null
                : Border.all(
                    color: tokens.outlineVariant.withValues(alpha: 0.5),
                    width: 1,
                  ),
          ),
          child: Text(
            label,
            style: ReelVaultTypography.labelMd.copyWith(
              color: isSelected ? tokens.surface : tokens.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
