import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/navigation/app_nav.dart';
import 'package:my_reels/core/widgets/reel_vault_bottom_nav_bar.dart';
import 'package:my_reels/features/folders/presentation/folders_screen.dart';
import 'package:my_reels/features/home/presentation/home_screen.dart';
import 'package:my_reels/features/reels_feed/presentation/reels_feed_screen.dart';
import 'package:my_reels/features/saved_clips/presentation/saved_clips_screen.dart';
import 'package:my_reels/features/search/presentation/search_screen.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

Widget _tabTransition(Widget child, Animation<double> animation) {
  final curved = CurvedAnimation(
    parent: animation,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  return FadeTransition(
    opacity: curved,
    child: SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 0.02),
        end: Offset.zero,
      ).animate(curved),
      child: child,
    ),
  );
}

class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final activeTab = ref.watch(appNavTabProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: tokens.surface,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: tokens.surface,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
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
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 240),
                        reverseDuration: const Duration(milliseconds: 160),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        layoutBuilder: (currentChild, previousChildren) => Stack(
                          fit: StackFit.expand,
                          children: [
                            ...previousChildren,
                            ?currentChild,
                          ],
                        ),
                        transitionBuilder: _tabTransition,
                        child: KeyedSubtree(
                          key: ValueKey<AppNavTab>(activeTab),
                          child: switch (activeTab) {
                            AppNavTab.home => const HomeScreen(),
                            AppNavTab.search => const SearchScreen(),
                            AppNavTab.folders => const FoldersScreen(),
                            AppNavTab.reels => const ReelsFeedScreen(),
                            AppNavTab.saved => const SavedClipsScreen(),
                          },
                        ),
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
    );
  }
}
