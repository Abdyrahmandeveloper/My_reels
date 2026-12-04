import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/features/home/domain/home_models.dart';
import 'package:my_reels/features/home/presentation/home_notifier.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:my_reels/features/story_viewer/presentation/story_viewer_screen.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class FolderStoriesBar extends ConsumerWidget {
  const FolderStoriesBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final stories = ref.watch(homeStoriesProvider);
    final selectedStoryId = ref.watch(
      homeNotifierProvider.select((s) => s.selectedStoryId),
    );

    if (stories.isEmpty) return const SizedBox.shrink();

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(bottom: BorderSide(color: tokens.divider, width: 1)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: ReelVaultTokens.gutterMd),
        child: SizedBox(
          height: 84,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: ReelVaultTokens.gutterLg,
            ),
            itemCount: stories.length,
            separatorBuilder: (_, _) =>
                const SizedBox(width: ReelVaultTokens.gutterLg),
            itemBuilder: (context, index) {
              final story = stories[index];
              final isSelected = story.id == selectedStoryId;
              return _FolderStoryItem(
                story: story,
                isSelected: isSelected,
                onTap: () {
                  ref.read(homeNotifierProvider.notifier).selectStory(story.id);
                  StoryViewerScreen.open(ref, context, folderId: story.id);
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _FolderStoryItem extends StatelessWidget {
  const _FolderStoryItem({
    required this.story,
    required this.isSelected,
    required this.onTap,
  });

  final FolderStory story;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final Color ringColor = switch (story.ringTone) {
      StoryRingTone.accent => tokens.accent,
      StoryRingTone.primary => tokens.primary.withValues(alpha: 0.7),
      StoryRingTone.subtle => tokens.outlineVariant,
    };
    final Color outerBg = story.usesLibraryIcon
        ? tokens.surfaceContainer
        : tokens.surface;
    final Color labelColor = isSelected
        ? tokens.onSurface
        : tokens.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${story.label} folder story, ${story.clipCount} clips',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              padding: const EdgeInsets.all(ReelVaultTokens.gutterXs),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: outerBg,
                border: Border.all(
                  color: isSelected ? tokens.accent : ringColor,
                  width: 2,
                ),
              ),
              child: story.usesLibraryIcon || story.cover == null
                  ? DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tokens.surfaceContainerHigh,
                      ),
                      child: Center(
                        child: Icon(
                          MaterialSymbols.videoLibrary,
                          size: 24,
                          color: tokens.accent,
                        ),
                      ),
                    )
                  : ClipOval(
                      child: MediaThumbnail(
                        image: story.cover!,
                        decodeSize: 168,
                      ),
                    ),
            ),
            const SizedBox(height: ReelVaultTokens.gutterXs),
            Text(
              story.label,
              style: ReelVaultTypography.labelSm.copyWith(color: labelColor),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
