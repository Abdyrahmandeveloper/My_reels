import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/core/widgets/my_reels_sheet.dart';
import 'package:my_reels/features/folders/domain/folders_models.dart';
import 'package:my_reels/features/folders/presentation/folders_notifier.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class FoldersHeaderBar extends ConsumerWidget {
  const FoldersHeaderBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final totalClipsLabel = ref.watch(
      foldersNotifierProvider.select((s) => s.totalClipsLabel),
    );
    final gridView = ref.watch(
      foldersNotifierProvider.select((s) => s.gridView),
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
                      _HeaderIconButton(
                        // The icon shows the layout the tap will switch to.
                        icon: gridView
                            ? MaterialSymbols.viewList
                            : MaterialSymbols.gridView,
                        semanticLabel: gridView
                            ? 'Switch to list view'
                            : 'Switch to grid view',
                        onTap: () => ref
                            .read(foldersNotifierProvider.notifier)
                            .toggleView(),
                      ),
                      const SizedBox(width: ReelVaultTokens.gutterMd),
                      _HeaderIconButton(
                        icon: MaterialSymbols.swapVert,
                        semanticLabel: 'Sort folders',
                        onTap: () => _showSortSheet(context, ref),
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

/// Tappable header icon: the bare glyphs here had no gesture at all, so both
/// buttons in the corner did nothing.
class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Semantics(
      button: true,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Center(child: Icon(icon, size: 24, color: tokens.onSurface)),
        ),
      ),
    );
  }
}

Future<void> _showSortSheet(BuildContext context, WidgetRef ref) {
  return showMyReelsSheet<void>(
    context,
    builder: (sheetContext) => Consumer(
      builder: (context, sheetRef, _) {
        final tokens = context.tokens;
        final selected = sheetRef.watch(
          foldersNotifierProvider.select((s) => s.selectedFilter),
        );

        return MyReelsSheet(
          children: [
            const MyReelsSheetGrabber(),
            MyReelsSheetHeader(
              title: 'Sort folders',
              subtitle: 'Choose how your albums are ordered',
              onClose: () => Navigator.of(sheetContext).maybePop(),
            ),
            for (final mode in FolderFilterMode.values)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  sheetRef
                      .read(foldersNotifierProvider.notifier)
                      .selectFilter(mode);
                  Navigator.of(sheetContext).maybePop();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: ReelVaultTokens.gutterLg,
                    vertical: ReelVaultTokens.gutterMd,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          mode.label,
                          style: ReelVaultTypography.titleMd.copyWith(
                            color: mode == selected
                                ? tokens.onSurface
                                : tokens.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Icon(
                        mode == selected
                            ? MaterialSymbols.checkCircleFilled
                            : MaterialSymbols.checkCircle,
                        size: 20,
                        color: mode == selected
                            ? tokens.accent
                            : tokens.outlineVariant,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _FolderFilterPills extends ConsumerWidget {
  const _FolderFilterPills();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedFilter = ref.watch(
      foldersNotifierProvider.select((s) => s.selectedFilter),
    );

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
            onTap: () =>
                ref.read(foldersNotifierProvider.notifier).selectFilter(mode),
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
            color: isSelected ? tokens.onSurface : tokens.surfaceContainerHigh,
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
