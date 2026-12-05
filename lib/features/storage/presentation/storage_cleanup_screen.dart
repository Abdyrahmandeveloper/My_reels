import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/core/widgets/my_reels_sheet.dart';
import 'package:my_reels/core/widgets/pressable_scale.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/interactions_notifier.dart';
import 'package:my_reels/features/library/presentation/library_notifier.dart';
import 'package:my_reels/features/library/presentation/library_prefs_notifier.dart';
import 'package:my_reels/features/library/presentation/watch_history_notifier.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:my_reels/features/video_actions/presentation/video_details_sheet.dart';
import 'package:my_reels/features/video_actions/domain/video_action_models.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';
import 'package:photo_manager/photo_manager.dart';

/// Finds the clips worth cleaning up: the biggest files, repeated recordings
/// and clips nobody has opened for a month.
class StorageCleanupScreen extends ConsumerWidget {
  const StorageCleanupScreen({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 240),
        reverseTransitionDuration: const Duration(milliseconds: 160),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const StorageCleanupScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final library = ref.watch(libraryProvider.select((state) => state.library));
    final interactions = ref.watch(interactionsProvider);
    final prefs = ref.watch(libraryPrefsProvider);
    final history = ref.watch(watchHistoryProvider);
    final now = DateTime.now();

    final videos = [
      for (final video in library?.videos ?? const <GalleryVideo>[])
        if (!interactions.isHidden(video.id) &&
            video.folderIds.any(prefs.isVisible))
          video,
    ];
    final big = _bigVideos(videos);
    final duplicates = _duplicateGroups(videos);
    final stale = _staleVideos(videos, history, now);
    final duplicateBytes = duplicates.fold<int>(
      0,
      (sum, group) =>
          sum +
          group.skip(1).fold<int>(0, (inner, video) => inner + video.sizeBytes),
    );
    final staleBytes = stale.fold<int>(0, (sum, video) => sum + video.sizeBytes);
    final totalBytes = videos.fold<int>(0, (sum, video) => sum + video.sizeBytes);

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
                  _CleanupHeader(onBack: () => Navigator.of(context).maybePop()),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.only(
                        bottom: ReelVaultTokens.section,
                      ),
                      children: [
                        _SummaryCard(
                          totalBytes: totalBytes,
                          clipCount: videos.length,
                          reclaimableBytes: duplicateBytes + staleBytes,
                        ),
                        _SectionHeader(
                          title: 'Big videos',
                          subtitle: 'Largest clips on this device',
                          count: big.length,
                        ),
                        if (big.isEmpty)
                          const _EmptySection(label: 'No large clips found.')
                        else
                          for (final video in big)
                            _CleanupRow(
                              video: video,
                              detail:
                                  '${video.sizeLabel} · ${video.durationLabel}',
                            ),
                        _SectionHeader(
                          title: 'Duplicates',
                          subtitle: 'Same length and size, stored twice',
                          count: duplicates.length,
                        ),
                        if (duplicates.isEmpty)
                          const _EmptySection(label: 'No duplicate clips found.')
                        else
                          for (final group in duplicates)
                            for (final video in group)
                              _CleanupRow(
                                video: video,
                                detail:
                                    '${video.sizeLabel} · copied ${group.length}×',
                              ),
                        _SectionHeader(
                          title: 'Not watched in 30 days',
                          subtitle: 'Old clips you never open',
                          count: stale.length,
                        ),
                        if (stale.isEmpty)
                          const _EmptySection(
                            label: 'Nothing has been gathering dust.',
                          )
                        else
                          for (final video in stale)
                            _CleanupRow(
                              video: video,
                              detail:
                                  '${video.sizeLabel} · ${relativeDateLabel(video.createdAt, now: now)}',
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

  List<GalleryVideo> _bigVideos(List<GalleryVideo> videos) {
    final sorted = List<GalleryVideo>.of(videos)
      ..sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes));
    final large = [
      for (final video in sorted)
        if (video.sizeBytes >= 80 * 1024 * 1024) video,
    ];
    return (large.isEmpty ? sorted : large).take(10).toList();
  }

  List<List<GalleryVideo>> _duplicateGroups(List<GalleryVideo> videos) {
    final groups = <String, List<GalleryVideo>>{};
    for (final video in videos) {
      final megabytes = (video.sizeBytes / (1024 * 1024)).round();
      final key = '${video.duration.inSeconds}-$megabytes';
      if (video.sizeBytes <= 0) continue;
      groups.putIfAbsent(key, () => <GalleryVideo>[]).add(video);
    }
    return [
      for (final group in groups.values)
        if (group.length > 1) group,
    ];
  }

  List<GalleryVideo> _staleVideos(
    List<GalleryVideo> videos,
    WatchHistoryState history,
    DateTime now,
  ) {
    final cutoff = now.subtract(const Duration(days: 30));
    final result = [
      for (final video in videos)
        if (video.createdAt.isBefore(cutoff) &&
            (history.watchedAt(video.id) == null ||
                history.watchedAt(video.id)!.isBefore(cutoff)))
          video,
    ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return result.take(12).toList();
  }
}

class _CleanupHeader extends StatelessWidget {
  const _CleanupHeader({required this.onBack});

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
              child: SizedBox(
                width: 36,
                height: 36,
                child: Icon(
                  MaterialSymbols.arrowBack,
                  size: 24,
                  color: tokens.onSurface,
                ),
              ),
            ),
            const SizedBox(width: ReelVaultTokens.gutterMd),
            const Expanded(
              child: Text(
                'Storage cleanup',
                style: ReelVaultTypography.headlineMd,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.totalBytes,
    required this.clipCount,
    required this.reclaimableBytes,
  });

  final int totalBytes;
  final int clipCount;
  final int reclaimableBytes;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      margin: const EdgeInsets.all(ReelVaultTokens.gutterLg),
      padding: const EdgeInsets.all(ReelVaultTokens.gutterLg),
      decoration: BoxDecoration(
        color: tokens.surfaceContainer,
        borderRadius: BorderRadius.circular(ReelVaultTokens.radiusLg),
        border: Border.all(
          color: tokens.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your reels use ${formatBytes(totalBytes)}',
            style: ReelVaultTypography.titleLg,
          ),
          const SizedBox(height: ReelVaultTokens.gutterXs),
          Text(
            '$clipCount videos · about ${formatBytes(reclaimableBytes)} '
            'can be cleaned up',
            style: ReelVaultTypography.labelSm.copyWith(
              color: tokens.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: ReelVaultTokens.gutterMd),
          ClipRRect(
            borderRadius: BorderRadius.circular(ReelVaultTokens.radiusFull),
            child: LinearProgressIndicator(
              value: totalBytes <= 0
                  ? 0
                  : (reclaimableBytes / totalBytes).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: tokens.surfaceContainerHigh,
              valueColor: AlwaysStoppedAnimation<Color>(tokens.accent),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.subtitle,
    required this.count,
  });

  final String title;
  final String subtitle;
  final int count;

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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: ReelVaultTypography.titleMd),
                Text(
                  subtitle,
                  style: ReelVaultTypography.labelSm.copyWith(
                    color: tokens.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Text(
            formatCount(count),
            style: ReelVaultTypography.monoSm.copyWith(
              color: tokens.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySection extends StatelessWidget {
  const _EmptySection({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ReelVaultTokens.gutterLg,
        vertical: ReelVaultTokens.gutterSm,
      ),
      child: Text(
        label,
        style: ReelVaultTypography.bodyMd.copyWith(
          color: tokens.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _CleanupRow extends ConsumerWidget {
  const _CleanupRow({required this.video, required this.detail});

  final GalleryVideo video;
  final String detail;

  Future<void> _openActions(BuildContext context, WidgetRef ref) async {
    final action = await showMyReelsSheet<_CleanupAction>(
      context,
      builder: (sheetContext) => MyReelsSheet(
        children: [
          const MyReelsSheetGrabber(),
          MyReelsSheetHeader(
            title: video.fileName,
            subtitle: '$detail · ${video.folderName}',
            onClose: () => Navigator.of(sheetContext).maybePop(),
          ),
          _ActionRow(
            icon: MaterialSymbols.info,
            label: 'Video details',
            onTap: () => Navigator.of(sheetContext).pop(_CleanupAction.info),
          ),
          _ActionRow(
            icon: MaterialSymbols.folderOff,
            label: 'Remove from My Reels',
            onTap: () => Navigator.of(sheetContext).pop(_CleanupAction.hide),
          ),
          _ActionRow(
            icon: MaterialSymbols.delete,
            label: 'Delete from device',
            color: context.tokens.error,
            onTap: () => Navigator.of(sheetContext).pop(_CleanupAction.delete),
          ),
        ],
      ),
    );
    if (action == null || !context.mounted) return;

    if (action == _CleanupAction.info) {
      final clip = _clipInfo(ref);
      if (clip == null) return;
      await showVideoDetailsSheet(context, info: clip);
      return;
    }

    if (action == _CleanupAction.hide) {
      ref.read(interactionsProvider.notifier).hide(video.id);
      return;
    }

    final confirmed = await _confirmDeviceDelete(context);
    if (!confirmed || !context.mounted) return;
    await _deleteFromDevice(context, ref);
  }

  VideoFileInfo? _clipInfo(WidgetRef ref) {
    final library = ref.read(libraryProvider).library;
    final folder = library?.folderById(video.folderIds.firstOrNull ?? '');
    return VideoFileInfo(
      id: video.id,
      fileName: video.fileName,
      folderName: folder?.name ?? video.folderName,
      folderPath: video.folderPath,
      thumbnail: video.thumbnail,
      dateLabel: video.dateLabel,
      timeLabel: video.timeLabel,
      durationLabel: video.durationLabel,
      sizeLabel: video.sizeLabel,
      resolution: video.resolutionLabel,
      devicePath: '${video.folderPath}/${video.fileName}',
    );
  }

  Future<bool> _confirmDeviceDelete(BuildContext context) async {
    final tokens = context.tokens;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: tokens.surfaceContainer,
        title: const Text('Delete permanently?', style: ReelVaultTypography.titleLg),
        content: Text(
          '${video.fileName} will be removed from your device gallery. '
          'This cannot be undone.',
          style: ReelVaultTypography.bodyMd.copyWith(
            color: tokens.onSurfaceVariant,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text('Delete', style: TextStyle(color: tokens.error)),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _deleteFromDevice(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final deletedIds = await PhotoManager.editor.deleteWithIds([video.id]);
      if (deletedIds.isEmpty) {
        messenger?.showSnackBar(
          const SnackBar(content: Text('The device did not delete this clip.')),
        );
        return;
      }
      await ref.read(libraryProvider.notifier).load(force: true);
    } catch (_) {
      messenger?.showSnackBar(
        const SnackBar(content: Text('Could not delete this clip.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ReelVaultTokens.gutterLg,
        vertical: ReelVaultTokens.gutterXs,
      ),
      child: Row(
        children: [
          PressableScale(
            onTap: () => _openActions(context, ref),
            semanticLabel: 'Clean up ${video.fileName}',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(ReelVaultTokens.radiusMd),
              child: MediaThumbnail(
                image: video.thumbnail,
                width: 56,
                height: 56,
                decodeSize: 168,
              ),
            ),
          ),
          const SizedBox(width: ReelVaultTokens.gutterMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  video.fileName,
                  style: ReelVaultTypography.titleMd,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  detail,
                  style: ReelVaultTypography.monoSm.copyWith(
                    color: tokens.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          PressableScale(
            onTap: () => _openActions(context, ref),
            semanticLabel: 'Clean up ${video.fileName}',
            child: Icon(
              MaterialSymbols.delete,
              size: 20,
              color: tokens.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

enum _CleanupAction { info, hide, delete }

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final resolved = color ?? tokens.onSurface;

    return PressableScale(
      onTap: onTap,
      semanticLabel: label,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: ReelVaultTokens.gutterSm,
          vertical: ReelVaultTokens.gutterMd,
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: resolved),
            const SizedBox(width: ReelVaultTokens.gutterMd),
            Expanded(
              child: Text(
                label,
                style: ReelVaultTypography.titleMd.copyWith(color: resolved),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
