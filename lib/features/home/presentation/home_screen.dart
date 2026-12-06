import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/core/navigation/app_nav.dart';
import 'package:my_reels/core/navigation/app_route_observer.dart';
import 'package:my_reels/features/activity/presentation/activity_screen.dart';
import 'package:my_reels/features/home/presentation/home_notifier.dart';
import 'package:my_reels/features/home/presentation/widgets/folder_stories_bar.dart';
import 'package:my_reels/features/home/presentation/widgets/home_feed_sheet.dart';
import 'package:my_reels/features/home/presentation/widgets/home_library_sheet.dart';
import 'package:my_reels/features/home/presentation/widgets/home_top_bar.dart';
import 'package:my_reels/features/home/presentation/widgets/reel_post_card.dart';
import 'package:my_reels/features/settings/presentation/settings_screen.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with RouteAware {
  bool _routeVisible = true;
  bool _routeSubscribed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeSubscribed) return;
    final route = ModalRoute.of(context);
    if (route is! PageRoute) return;
    appRouteObserver.subscribe(this, route);
    _routeSubscribed = true;
  }

  @override
  void didPush() {
    if (mounted) setState(() => _routeVisible = true);
  }

  @override
  void didPopNext() {
    if (mounted) setState(() => _routeVisible = true);
  }

  @override
  void didPushNext() {
    if (mounted) setState(() => _routeVisible = false);
  }

  @override
  void didPop() {
    if (mounted) setState(() => _routeVisible = false);
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final clips = ref.watch(homeClipsProvider);
    final tabActive = ref.watch(appNavTabProvider) == AppNavTab.home;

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
                  itemBuilder: (context, index) {
                    final clip = clips[index];
                    return ReelPostCard(
                      // Keyed by clip so a card keeps its own player when the
                      // list changes around it (a delete while scrolling).
                      key: ValueKey<String>(clip.id),
                      clip: clip,
                      active: tabActive && _routeVisible,
                    );
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }
}
