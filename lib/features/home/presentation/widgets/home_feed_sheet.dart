import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/core/widgets/my_reels_sheet.dart';
import 'package:my_reels/core/widgets/my_reels_switch.dart';
import 'package:my_reels/core/widgets/pressable_scale.dart';
import 'package:my_reels/features/home/domain/home_models.dart';
import 'package:my_reels/features/home/presentation/home_notifier.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

Future<void> showHomeFeedSheet(BuildContext context) {
  return showMyReelsSheet<void>(
    context,
    builder: (sheetContext) => Consumer(
      builder: (context, ref, _) {
        final state = ref.watch(homeNotifierProvider);
        final notifier = ref.read(homeNotifierProvider.notifier);

        return MyReelsSheet(
          children: [
            const MyReelsSheetGrabber(),
            MyReelsSheetHeader(
              title: 'Feed Settings',
              subtitle: 'Control how clips appear on Home',
              onClose: () => Navigator.of(sheetContext).maybePop(),
            ),
            Text(
              'FEED ORDER',
              style: ReelVaultTypography.labelSm.copyWith(
                color: context.tokens.accent,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
              ),
            ),
            for (final mode in HomeSortMode.values)
              _FeedSortRow(
                mode: mode,
                selected: state.sortMode == mode,
                onTap: () => notifier.setSortMode(mode),
              ),
            Text(
              'FILTERS',
              style: ReelVaultTypography.labelSm.copyWith(
                color: context.tokens.accent,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
              ),
            ),
            _FeedToggleRow(
              title: 'Liked clips only',
              subtitle: 'Show only clips you have liked',
              value: state.likedOnly,
              onChanged: notifier.setLikedOnly,
            ),
            _FeedToggleRow(
              title: 'Hide saved clips',
              subtitle: 'Keep bookmarked clips out of Home',
              value: state.hideSaved,
              onChanged: notifier.setHideSaved,
            ),
          ],
        );
      },
    ),
  );
}

class _FeedSortRow extends StatelessWidget {
  const _FeedSortRow({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final HomeSortMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final icon = switch (mode) {
      HomeSortMode.shuffle => MaterialSymbols.shuffle,
      HomeSortMode.newest || HomeSortMode.oldest => MaterialSymbols.swapVert,
    };

    return PressableScale(
      onTap: onTap,
      semanticLabel: mode.label,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: ReelVaultTokens.gutterMd,
          vertical: ReelVaultTokens.gutterSm,
        ),
        decoration: BoxDecoration(
          color: selected
              ? tokens.accent.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(ReelVaultTokens.radiusMd),
          border: Border.all(
            color: selected
                ? tokens.accent.withValues(alpha: 0.55)
                : tokens.outlineVariant.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: tokens.onSurfaceVariant),
            const SizedBox(width: ReelVaultTokens.gutterMd),
            Expanded(
              child: Text(
                mode.label,
                style: ReelVaultTypography.bodyMd.copyWith(
                  color: selected ? tokens.onSurface : tokens.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            Icon(
              selected
                  ? MaterialSymbols.checkCircleFilled
                  : MaterialSymbols.checkCircle,
              size: 20,
              color: selected ? tokens.accent : tokens.outlineVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _FeedToggleRow extends StatelessWidget {
  const _FeedToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: ReelVaultTypography.titleMd),
              const SizedBox(height: ReelVaultTokens.gutterXs),
              Text(
                subtitle,
                style: ReelVaultTypography.labelSm.copyWith(
                  color: tokens.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: ReelVaultTokens.gutterMd),
        MyReelsSwitch(value: value, onChanged: onChanged, semanticLabel: title),
      ],
    );
  }
}
