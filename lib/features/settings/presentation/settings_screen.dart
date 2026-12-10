import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/core/widgets/my_reels_switch.dart';
import 'package:my_reels/core/widgets/pressable_scale.dart';
import 'package:my_reels/features/home/domain/home_models.dart';
import 'package:my_reels/features/home/presentation/home_notifier.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/interactions_notifier.dart';
import 'package:my_reels/features/library/presentation/library_notifier.dart';
import 'package:my_reels/features/library/presentation/library_prefs_notifier.dart';
import 'package:my_reels/features/reels_feed/domain/reels_feed_models.dart';
import 'package:my_reels/features/reels_feed/presentation/reels_feed_notifier.dart';
import 'package:my_reels/features/library/presentation/watch_history_notifier.dart';
import 'package:my_reels/features/settings/presentation/settings_notifier.dart';
import 'package:my_reels/features/settings/presentation/visible_folders_screen.dart';
import 'package:my_reels/features/storage/presentation/storage_cleanup_screen.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 240),
        reverseTransitionDuration: const Duration(milliseconds: 160),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const SettingsScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final settings = ref.watch(settingsNotifierProvider);
    final library = ref.watch(libraryProvider.select((s) => s.library));
    final prefs = ref.watch(libraryPrefsProvider);
    final folders =
        library?.folders
            .where((folder) => !folder.isAll && !folder.isLiked)
            .toList() ??
        const <GalleryFolder>[];
    final visibleFolders = folders
        .where((folder) => prefs.isVisible(folder.id))
        .length;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Color(0xFF0B0D10),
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
              child: Column(
                children: [
                  _SettingsHeader(
                    onBack: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.only(
                        bottom: ReelVaultTokens.section,
                      ),
                      children: [
                        const _LibrarySummaryStrip(),
                        const _SectionLabel('Playback'),
                        const _SwipeSpeedSlider(),
                        _SettingsRow(
                          icon: MaterialSymbols.volumeOff,
                          title: 'Start Videos Muted',
                          subtitle: 'Tap the sound icon anytime to unmute',
                          trailing: MyReelsSwitch(
                            value: settings.startMuted,
                            semanticLabel: 'Start Videos Muted',
                            onChanged: (_) => ref
                                .read(settingsNotifierProvider.notifier)
                                .toggleStartMuted(),
                          ),
                        ),
                        _SettingsRow(
                          icon: MaterialSymbols.repeat,
                          title: 'Auto-Loop Clips',
                          subtitle: 'Replay current video until you swipe',
                          trailing: MyReelsSwitch(
                            value: settings.autoLoop,
                            semanticLabel: 'Auto-Loop Clips',
                            onChanged: (_) => ref
                                .read(settingsNotifierProvider.notifier)
                                .toggleAutoLoop(),
                          ),
                        ),
                        _SettingsRow(
                          icon: MaterialSymbols.shuffle,
                          title: 'Default Feed Order',
                          subtitle: 'Applied when opening My Reels',
                          onTap: () {
                            final next =
                                FeedOrder.values[(settings.feedOrder.index +
                                        1) %
                                    FeedOrder.values.length];
                            ref
                                .read(settingsNotifierProvider.notifier)
                                .cycleFeedOrder();
                            ref
                                .read(reelsFeedNotifierProvider.notifier)
                                .selectSortMode(switch (next) {
                                  FeedOrder.shuffle => ReelsSortMode.shuffle,
                                  FeedOrder.newest => ReelsSortMode.newest,
                                  FeedOrder.oldest => ReelsSortMode.oldest,
                                });
                            ref.read(homeNotifierProvider.notifier).setSortMode(
                              switch (next) {
                                FeedOrder.shuffle => HomeSortMode.shuffle,
                                FeedOrder.newest => HomeSortMode.newest,
                                FeedOrder.oldest => HomeSortMode.oldest,
                              },
                            );
                          },
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                settings.feedOrder.label,
                                style: ReelVaultTypography.labelMd.copyWith(
                                  color: tokens.accent,
                                ),
                              ),
                              Icon(
                                MaterialSymbols.chevronRight,
                                size: 20,
                                color: tokens.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                        const _SectionDivider(),
                        const _SectionLabel('Gallery & Folders'),
                        _SettingsRow(
                          icon: MaterialSymbols.folderOpen,
                          title: 'Visible Folders',
                          subtitle: 'Choose which device albums appear in feed',
                          onTap: () => VisibleFoldersScreen.open(context),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$visibleFolders / ${folders.length}',
                                style: ReelVaultTypography.monoSm.copyWith(
                                  color: tokens.onSurfaceVariant,
                                ),
                              ),
                              Icon(
                                MaterialSymbols.chevronRight,
                                size: 20,
                                color: tokens.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                        _SettingsRow(
                          icon: MaterialSymbols.timer,
                          title: 'Hide Clips Under 3s',
                          subtitle: 'Skip accidental short recordings',
                          trailing: MyReelsSwitch(
                            value: settings.hideShortClips,
                            semanticLabel: 'Hide Clips Under 3s',
                            onChanged: (_) => ref
                                .read(settingsNotifierProvider.notifier)
                                .toggleHideShortClips(),
                          ),
                        ),
                        _SettingsRow(
                          icon: MaterialSymbols.sync,
                          title: 'Auto-Scan Device Storage',
                          subtitle: 'Detect new videos in background',
                          trailing: MyReelsSwitch(
                            value: settings.autoScan,
                            semanticLabel: 'Auto-Scan Device Storage',
                            onChanged: (_) => ref
                                .read(settingsNotifierProvider.notifier)
                                .toggleAutoScan(),
                          ),
                        ),
                        const _SectionDivider(),
                        const _SectionLabel('Storage & Safety'),
                        _SettingsRow(
                          icon: MaterialSymbols.delete,
                          title: 'Storage Cleanup',
                          subtitle:
                              'Big videos, duplicates and clips you never open',
                          onTap: () => StorageCleanupScreen.open(context),
                          trailing: Icon(
                            MaterialSymbols.chevronRight,
                            size: 20,
                            color: tokens.onSurfaceVariant,
                          ),
                        ),
                        _SettingsRow(
                          icon: MaterialSymbols.delete,
                          title: 'Confirm Before Deleting',
                          subtitle: 'Ask before removing files from device',
                          trailing: MyReelsSwitch(
                            value: settings.confirmDelete,
                            semanticLabel: 'Confirm Before Deleting',
                            onChanged: (_) => ref
                                .read(settingsNotifierProvider.notifier)
                                .toggleConfirmDelete(),
                          ),
                        ),
                        const _ThumbnailCacheRow(),
                        const _SectionDivider(),
                        PressableScale(
                          onTap: () {
                            ref
                                .read(settingsNotifierProvider.notifier)
                                .resetPreferences();
                            ref
                                .read(interactionsProvider.notifier)
                                .restoreAll();
                            ref.read(watchHistoryProvider.notifier).clear();
                            ref.read(libraryPrefsProvider.notifier).resetAll();
                            ref
                                .read(reelsFeedNotifierProvider.notifier)
                                .selectSortMode(ReelsSortMode.newest);
                            ref
                                .read(homeNotifierProvider.notifier)
                                .setSortMode(HomeSortMode.newest);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: ReelVaultTokens.gutterLg,
                              vertical: ReelVaultTokens.gutterMd,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  MaterialSymbols.restartAlt,
                                  size: 22,
                                  color: tokens.error,
                                ),
                                const SizedBox(width: ReelVaultTokens.gutterMd),
                                Expanded(
                                  child: Text(
                                    'Reset Hashtags & Preferences',
                                    style: ReelVaultTypography.titleMd.copyWith(
                                      color: tokens.error,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsHeader extends StatelessWidget {
  const _SettingsHeader({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: tokens.outlineVariant.withValues(alpha: 0.4),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          ReelVaultTokens.gutterLg,
          ReelVaultTokens.gutterLg,
          ReelVaultTokens.gutterLg,
          ReelVaultTokens.gutterMd,
        ),
        child: Row(
          children: [
            PressableScale(
              onTap: onBack,
              semanticLabel: 'Go back',
              scale: 0.95,
              child: Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(shape: BoxShape.circle),
                child: Icon(
                  MaterialSymbols.arrowBack,
                  size: 24,
                  color: tokens.onSurface,
                ),
              ),
            ),
            const SizedBox(width: ReelVaultTokens.gutterMd),
            const Expanded(
              child: Text('Settings', style: ReelVaultTypography.headlineMd),
            ),
            Text(
              'v2.0.7',
              style: ReelVaultTypography.monoSm.copyWith(
                color: tokens.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LibrarySummaryStrip extends ConsumerWidget {
  const _LibrarySummaryStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final library = ref.watch(libraryProvider.select((s) => s.library));
    final folderCount =
        library?.folders
            .where((folder) => !folder.isAll && !folder.isLiked)
            .length ??
        0;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: tokens.outlineVariant.withValues(alpha: 0.3),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: ReelVaultTokens.gutterLg,
          vertical: ReelVaultTokens.gutterLg,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tokens.surfaceContainerHigh,
              ),
              child: Icon(
                MaterialSymbols.videoLibrary,
                size: 22,
                color: tokens.accent,
              ),
            ),
            const SizedBox(width: ReelVaultTokens.gutterMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('My Reels', style: ReelVaultTypography.titleMd),
                  Text(
                    '${formatClipCount(library?.videos.length ?? 0)} · '
                    '$folderCount folders · '
                    '${formatBytes(library?.totalBytes ?? 0)}',
                    style: ReelVaultTypography.monoSm.copyWith(
                      color: tokens.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Text(
              'Local',
              style: ReelVaultTypography.labelSm.copyWith(color: tokens.accent),
            ),
          ],
        ),
      ),
    );
  }
}

class _SwipeSpeedSlider extends ConsumerWidget {
  const _SwipeSpeedSlider();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final speed = ref.watch(
      settingsNotifierProvider.select((s) => s.snapSpeed),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        ReelVaultTokens.gutterLg,
        ReelVaultTokens.gutterMd,
        ReelVaultTokens.gutterLg,
        ReelVaultTokens.gutterXs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                MaterialSymbols.speed,
                size: 22,
                color: tokens.onSurfaceVariant,
              ),
              const SizedBox(width: ReelVaultTokens.gutterMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Swipe Speed',
                      style: ReelVaultTypography.titleMd,
                    ),
                    Text(
                      'How fast the next reel lands after a swipe',
                      style: ReelVaultTypography.labelSm.copyWith(
                        color: tokens.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: ReelVaultTokens.gutterMd),
              Text(
                '${speed.toStringAsFixed(2)}×',
                style: ReelVaultTypography.labelMd.copyWith(
                  color: tokens.accent,
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              activeTrackColor: tokens.accent,
              inactiveTrackColor: tokens.surfaceContainerHigh,
              thumbColor: tokens.accent,
              overlayColor: tokens.accent.withValues(alpha: 0.16),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
            ),
            child: Slider(
              value: speed,
              min: SettingsNotifier.minSnapSpeed,
              max: SettingsNotifier.maxSnapSpeed,
              divisions: SettingsNotifier.snapSpeedSteps,
              semanticFormatterCallback: (value) =>
                  '${value.toStringAsFixed(2)} times the default speed',
              onChanged: (value) => ref
                  .read(settingsNotifierProvider.notifier)
                  .setSnapSpeed(value, persist: false),
              // Saved once, when the finger leaves the slider.
              onChangeEnd: (value) =>
                  ref.read(settingsNotifierProvider.notifier).setSnapSpeed(value),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThumbnailCacheRow extends ConsumerStatefulWidget {
  const _ThumbnailCacheRow();

  @override
  ConsumerState<_ThumbnailCacheRow> createState() =>
      _ThumbnailCacheRowState();
}

class _ThumbnailCacheRowState extends ConsumerState<_ThumbnailCacheRow> {
  bool _clearing = false;

  @override
  void initState() {
    super.initState();
    // The row must show what is in memory right now, not the value from the
    // last time settings was opened.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(settingsNotifierProvider.notifier).refreshCacheSize();
    });
  }

  Future<void> _clear() async {
    if (_clearing) return;
    setState(() => _clearing = true);
    try {
      await ref.read(settingsNotifierProvider.notifier).clearCache();
    } finally {
      if (mounted) setState(() => _clearing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final cache = ref.watch(settingsNotifierProvider);
    final disabled = _clearing || cache.cacheCleared;

    return _SettingsRow(
      icon: MaterialSymbols.cached,
      title: 'Thumbnail Cache',
      subtitle: _clearing ? 'Clearing thumbnails and Reels preload' : cache.cacheLabel,
      monoSubtitle: true,
      trailing: PressableScale(
        onTap: disabled ? null : _clear,
        semanticLabel: 'Clear thumbnail cache',
        child: Opacity(
          opacity: disabled ? 0.6 : 1,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: ReelVaultTokens.gutterMd,
              vertical: ReelVaultTokens.gutterXs,
            ),
            decoration: BoxDecoration(
              color: tokens.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(ReelVaultTokens.radiusFull),
            ),
            child: Text(
              _clearing
                  ? 'Clearing'
                  : cache.cacheCleared
                  ? 'Cleared'
                  : 'Clear',
              style: ReelVaultTypography.labelMd.copyWith(
                color: tokens.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        ReelVaultTokens.gutterLg,
        ReelVaultTokens.gutterMd,
        ReelVaultTokens.gutterLg,
        ReelVaultTokens.gutterXs,
      ),
      child: Text(
        label,
        style: ReelVaultTypography.labelMd.copyWith(
          color: tokens.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _SectionDivider extends StatelessWidget {
  const _SectionDivider();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Divider(
      height: ReelVaultTokens.gutterLg,
      thickness: 1,
      color: tokens.outlineVariant.withValues(alpha: 0.3),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.onTap,
    this.monoSubtitle = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback? onTap;
  final bool monoSubtitle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final TextStyle subtitleStyle = monoSubtitle
        ? ReelVaultTypography.monoSm.copyWith(color: tokens.onSurfaceVariant)
        : ReelVaultTypography.labelSm.copyWith(color: tokens.onSurfaceVariant);

    final row = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ReelVaultTokens.gutterLg,
        vertical: ReelVaultTokens.gutterMd,
      ),
      child: Row(
        children: [
          Icon(icon, size: 22, color: tokens.onSurfaceVariant),
          const SizedBox(width: ReelVaultTokens.gutterMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: ReelVaultTypography.titleMd),
                Text(
                  subtitle,
                  style: subtitleStyle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: ReelVaultTokens.gutterMd),
          trailing,
        ],
      ),
    );

    if (onTap == null) return row;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: row,
    );
  }
}
