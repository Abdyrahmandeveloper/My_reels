import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/core/navigation/app_nav.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/reels_feed/presentation/reels_feed_notifier.dart';
import 'package:my_reels/features/smart_collections/domain/smart_collection.dart';
import 'package:my_reels/features/smart_collections/presentation/smart_collections_notifier.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class SmartCollectionsBar extends ConsumerWidget {
  const SmartCollectionsBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final counts = ref.watch(smartCollectionCountsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: ReelVaultTokens.gutterLg,
          ),
          child: Row(
            children: [
              Icon(MaterialSymbols.tune, size: 18, color: tokens.accent),
              const SizedBox(width: ReelVaultTokens.gutterSm),
              const Text(
                'Smart collections',
                style: ReelVaultTypography.titleMd,
              ),
            ],
          ),
        ),
        const SizedBox(height: ReelVaultTokens.gutterSm),
        SizedBox(
          height: 104,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: ReelVaultTokens.gutterLg,
            ),
            itemCount: SmartCollection.values.length,
            separatorBuilder: (_, _) =>
                const SizedBox(width: ReelVaultTokens.gutterSm),
            itemBuilder: (context, index) => _SmartCollectionCard(
              collection: SmartCollection.values[index],
              count: counts[SmartCollection.values[index]] ?? 0,
            ),
          ),
        ),
        const SizedBox(height: ReelVaultTokens.gutterMd),
      ],
    );
  }
}

class _SmartCollectionCard extends ConsumerWidget {
  const _SmartCollectionCard({required this.collection, required this.count});

  final SmartCollection collection;
  final int count;

  IconData get _icon => switch (collection) {
    SmartCollection.longVideos => MaterialSymbols.timer,
    SmartCollection.portraitVideos => MaterialSymbols.photoCamera,
    SmartCollection.thisWeek => MaterialSymbols.refresh,
    SmartCollection.neverWatched => MaterialSymbols.movie,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;

    return Semantics(
      button: true,
      label: '${collection.label}, ${formatClipCount(count)}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          ref
              .read(reelsFeedNotifierProvider.notifier)
              .openCollection(collection);
          ref.read(appNavTabProvider.notifier).selectTab(AppNavTab.reels);
        },
        child: Container(
          width: 156,
          padding: const EdgeInsets.all(ReelVaultTokens.gutterMd),
          decoration: BoxDecoration(
            color: tokens.surfaceContainer,
            borderRadius: BorderRadius.circular(ReelVaultTokens.radiusLg),
            border: Border.all(
              color: tokens.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tokens.surfaceContainerHigh,
                ),
                child: Icon(_icon, size: 16, color: tokens.accent),
              ),
              const Spacer(),
              Text(
                collection.label,
                style: ReelVaultTypography.titleMd,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                formatClipCount(count),
                style: ReelVaultTypography.monoSm.copyWith(
                  color: tokens.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
