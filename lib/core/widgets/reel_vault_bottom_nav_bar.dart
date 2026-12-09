import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/core/navigation/app_nav.dart';
import 'package:my_reels/features/reels_feed/presentation/reels_feed_notifier.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class ReelVaultBottomNavBar extends ConsumerWidget {
  const ReelVaultBottomNavBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final selectedTab = ref.watch(appNavTabProvider);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(top: BorderSide(color: tokens.divider, width: 1)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: ReelVaultTokens.gutterXl,
          vertical: ReelVaultTokens.gutterMd,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _NavIconButton(
              label: 'Home',
              icon: selectedTab == AppNavTab.home
                  ? MaterialSymbols.homeFilled
                  : MaterialSymbols.home,
              isActive: selectedTab == AppNavTab.home,
              onTap: () => ref
                  .read(appNavTabProvider.notifier)
                  .selectTab(AppNavTab.home),
            ),
            _NavIconButton(
              label: 'Search',
              icon: selectedTab == AppNavTab.search
                  ? MaterialSymbols.searchFilled
                  : MaterialSymbols.search,
              isActive: selectedTab == AppNavTab.search,
              onTap: () => ref
                  .read(appNavTabProvider.notifier)
                  .selectTab(AppNavTab.search),
            ),
            _NavIconButton(
              label: 'Reels Feed',
              icon: selectedTab == AppNavTab.reels
                  ? MaterialSymbols.movieFilled
                  : MaterialSymbols.movie,
              isActive: selectedTab == AppNavTab.reels,
              onTap: () {
                // Scopes opened from Saved, a folder, a smart collection or a
                // search result are temporary. Tapping Reels always returns to
                // the whole-library feed instead of staying stuck in that
                // hand-off scope.
                ref.read(reelsFeedNotifierProvider.notifier).showAllVideos();
                if (selectedTab != AppNavTab.reels) {
                  ref
                      .read(appNavTabProvider.notifier)
                      .selectTab(AppNavTab.reels);
                }
              },
            ),
            _NavIconButton(
              label: 'Folders',
              icon: selectedTab == AppNavTab.folders
                  ? MaterialSymbols.folderOpenFilled
                  : MaterialSymbols.folderOpen,
              isActive: selectedTab == AppNavTab.folders,
              onTap: () => ref
                  .read(appNavTabProvider.notifier)
                  .selectTab(AppNavTab.folders),
            ),
            _NavIconButton(
              label: 'Saved Clips',
              icon: selectedTab == AppNavTab.saved
                  ? MaterialSymbols.bookmarksFilled
                  : MaterialSymbols.bookmarks,
              isActive: selectedTab == AppNavTab.saved,
              onTap: () => ref
                  .read(appNavTabProvider.notifier)
                  .selectTab(AppNavTab.saved),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavIconButton extends StatefulWidget {
  const _NavIconButton({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;

  @override
  State<_NavIconButton> createState() => _NavIconButtonState();
}

class _NavIconButtonState extends State<_NavIconButton> {
  bool _pressed = false;

  void _setPressed(bool pressed) {
    if (_pressed == pressed) return;
    setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Semantics(
      button: true,
      selected: widget.isActive,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onTap,
        // The whole area around the icon reacts, not only the glyph: a thumb
        // that lands a little off the icon still selects the tab and sees the
        // press, instead of a tap that seems to do nothing.
        child: SizedBox(
          width: 56,
          height: 48,
          child: Center(
            child: AnimatedScale(
              scale: _pressed ? 0.86 : 1,
              duration: const Duration(milliseconds: 110),
              curve: Curves.easeOut,
              child: Icon(
                widget.icon,
                size: 26,
                color: widget.isActive
                    ? tokens.onSurface
                    : tokens.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
