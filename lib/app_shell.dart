import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/navigation/app_nav.dart';
import 'package:my_reels/core/widgets/reel_vault_bottom_nav_bar.dart';
import 'package:my_reels/features/folders/presentation/folders_screen.dart';
import 'package:my_reels/features/home/presentation/home_screen.dart';
import 'package:my_reels/features/search/presentation/search_screen.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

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
                      child: _ShellTabContent(activeTab: activeTab),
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

class _ShellTabContent extends StatelessWidget {
  const _ShellTabContent({required this.activeTab});

  final AppNavTab activeTab;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return switch (activeTab) {
      AppNavTab.home => const HomeScreen(),
      AppNavTab.search => const SearchScreen(),
      AppNavTab.folders => const FoldersScreen(),
      AppNavTab.reels => Center(
          child: Text(
            'Reels Feed',
            style: ReelVaultTypography.titleLg.copyWith(
              color: tokens.onSurfaceVariant,
            ),
          ),
        ),
      AppNavTab.saved => Center(
          child: Text(
            'Saved Clips',
            style: ReelVaultTypography.titleLg.copyWith(
              color: tokens.onSurfaceVariant,
            ),
          ),
        ),
    };
  }
}
