import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/features/activity/presentation/activity_screen.dart';
import 'package:my_reels/features/home/presentation/home_notifier.dart';
import 'package:my_reels/features/home/presentation/widgets/folder_stories_bar.dart';
import 'package:my_reels/features/home/presentation/widgets/home_feed_sheet.dart';
import 'package:my_reels/features/home/presentation/widgets/home_library_sheet.dart';
import 'package:my_reels/features/home/presentation/widgets/home_top_bar.dart';
import 'package:my_reels/features/home/presentation/widgets/reel_post_card.dart';
import 'package:my_reels/features/settings/presentation/settings_screen.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final clips = ref.watch(homeClipsProvider);

    return Column(
      children: [
        HomeTopBar(
          onTitleTap: () => showHomeLibrarySheet(context, ref),
          onFavoritesTap: () => ActivityScreen.open(context),
          onFilterTap: () => showHomeFeedSheet(context),
          onSettingsTap: () => SettingsScreen.open(context),
        ),
        Expanded(
          child: CustomScrollView(
            slivers: [
              const SliverToBoxAdapter(child: FolderStoriesBar()),
              if (clips.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.all(ReelVaultTokens.section),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          MaterialSymbols.movie,
                          size: 44,
                          color: tokens.onSurfaceVariant,
                        ),
                        const SizedBox(height: ReelVaultTokens.gutterMd),
                        const Text(
                          'No clips match these filters',
                          style: ReelVaultTypography.titleMd,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: ReelVaultTokens.gutterXs),
                        Text(
                          'Adjust Feed Settings from the tune icon, or add videos to your gallery.',
                          textAlign: TextAlign.center,
                          style: ReelVaultTypography.bodyMd.copyWith(
                            color: tokens.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverList.builder(
                  itemCount: clips.length,
                  itemBuilder: (context, index) =>
                      ReelPostCard(clip: clips[index]),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
