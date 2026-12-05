import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/navigation/app_nav.dart';
import 'package:my_reels/core/playback/playback_coordinator.dart';
import 'package:my_reels/core/widgets/reel_vault_bottom_nav_bar.dart';
import 'package:my_reels/features/folders/presentation/folders_screen.dart';
import 'package:my_reels/features/home/presentation/home_screen.dart';
import 'package:my_reels/features/reels_feed/presentation/reels_feed_notifier.dart';
import 'package:my_reels/features/reels_feed/presentation/reels_feed_screen.dart';
import 'package:my_reels/features/saved_clips/presentation/saved_clips_screen.dart';
import 'package:my_reels/features/search/presentation/search_screen.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  /// Tabs are built on first visit and then kept alive, so Reels keeps its
  /// page, scroll position and playback controllers when the user comes back.
  final Set<AppNavTab> _builtTabs = <AppNavTab>{AppNavTab.reels};
  DateTime? _lastBackAt;

  void _handleBack() {
    final navigator = ref.read(appNavTabProvider.notifier);
    final activeTab = ref.read(appNavTabProvider);

    if (navigator.goBack()) return;
    if (activeTab != AppNavTab.reels) {
      // Returning to the feed always resumes the whole library, never the
      // temporary scope (a folder, Saved or a smart collection) that was open
      // before the user left the tab.
      ref.read(reelsFeedNotifierProvider.notifier).showAllVideos();
      navigator.resetToReels();
      return;
    }

    final now = DateTime.now();
    if (_lastBackAt != null &&
        now.difference(_lastBackAt!) <= const Duration(seconds: 2)) {
      SystemNavigator.pop();
      return;
    }
    _lastBackAt = now;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Press back again to exit My Reels'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Widget _tabView(AppNavTab tab) {
    return switch (tab) {
      AppNavTab.home => const HomeScreen(),
      AppNavTab.search => const SearchScreen(),
      AppNavTab.folders => const FoldersScreen(),
      AppNavTab.reels => const ReelsFeedScreen(),
      AppNavTab.saved => const SavedClipsScreen(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final activeTab = ref.watch(appNavTabProvider);
    _builtTabs.add(activeTab);

    // Tabs are kept alive, so their videos must be told to stop the moment
    // the user leaves the tab instead of relying on a later rebuild.
    ref.listen<AppNavTab>(appNavTabProvider, (previous, next) {
      if (previous == next) return;
      PlaybackCoordinator.instance.pauseAll();
    });

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: tokens.surface,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: tokens.surface,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          _handleBack();
        },
        child: Scaffold(
          backgroundColor: tokens.surface,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: ReelVaultTokens.shellMaxWidth,
                ),
                child: ColoredBox(
                  color: tokens.surface,
                  child: Column(
                    children: [
                      Expanded(
                        child: IndexedStack(
                          index: activeTab.index,
                          children: [
                            for (final tab in AppNavTab.values)
                              if (_builtTabs.contains(tab))
                                TickerMode(
                                  key: ValueKey<AppNavTab>(tab),
                                  enabled: tab == activeTab,
                                  child: _tabView(tab),
                                )
                              else
                                const SizedBox.shrink(),
                          ],
                        ),
                      ),
                      const ReelVaultBottomNavBar(),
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
