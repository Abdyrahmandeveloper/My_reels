import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/core/widgets/pressable_scale.dart';
import 'package:my_reels/features/folders/presentation/folder_cover_notifier.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/interactions_notifier.dart';
import 'package:my_reels/features/library/presentation/library_notifier.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:my_reels/features/reels_feed/presentation/open_video_as_reel.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 160),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const ActivityScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final offset =
              Tween<Offset>(
                begin: const Offset(0.08, 0),
                end: Offset.zero,
              ).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
              );
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(position: offset, child: child),
          );
        },
      ),
    );
  }

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  _ActivityFilter _filter = _ActivityFilter.all;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final library = ref.watch(libraryProvider.select((s) => s.library));
    final interactions = ref.watch(interactionsProvider);
    final covers = library == null
        ? const <String, MediaImage>{}
        : resolvedFolderCovers(
            library,
            ref.watch(folderCoverProvider).coverByFolder,
          );

    final entries = <_ActivityEntry>[];
    if (library != null) {
      for (final event in interactions.events) {
        if (interactions.isHidden(event.videoId)) continue;
        if (_filter != _ActivityFilter.all && event.kind.name != _filter.name) {
          continue;
        }
        final video = library.videoById(event.videoId);
        if (video == null) continue;
        final folder = library.folderOfVideo(video);
        entries.add(
          _ActivityEntry(
            event: event,
            video: video,
            folderName: folder?.name ?? video.folderName,
            folderAvatar:
                covers[folder?.id] ??
                folder?.cover?.thumbnail ??
                video.thumbnail,
          ),
        );
      }
    }

    final groups = _groupEntries(entries);

    return Scaffold(
      backgroundColor: tokens.surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: ReelVaultTokens.shellMaxWidth,
            ),
            child: Column(
              children: [
                _ActivityHeader(
                  onBack: () => Navigator.of(context).maybePop(),
                  likedCount: interactions.likedIds.length,
                ),
                _ActivityFilters(
                  selected: _filter,
                  onSelect: (filter) => setState(() => _filter = filter),
                ),
                Expanded(
                  child: entries.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(
                              ReelVaultTokens.section,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  MaterialSymbols.favorite,
                                  size: 40,
                                  color: Color(0xFF9CA3AF),
                                ),
                                const SizedBox(
                                  height: ReelVaultTokens.gutterMd,
                                ),
                                const Text(
                                  'No activity yet',
                                  style: ReelVaultTypography.titleLg,
                                ),
                                const SizedBox(
                                  height: ReelVaultTokens.gutterXs,
                                ),
                                Text(
                                  'Clips you like, save or tag will show up here.',
                                  textAlign: TextAlign.center,
                                  style: ReelVaultTypography.bodyMd.copyWith(
                                    color: tokens.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView(
                          padding: const EdgeInsets.only(
                            bottom: ReelVaultTokens.section,
                          ),
                          children: [
                            for (final group in groups) ...[
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  ReelVaultTokens.gutterLg,
                                  ReelVaultTokens.gutterSm,
                                  ReelVaultTokens.gutterLg,
                                  ReelVaultTokens.gutterXs,
                                ),
                                child: Text(
                                  group.label,
                                  style: ReelVaultTypography.titleMd,
                                ),
                              ),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: tokens.outlineVariant.withValues(
                                        alpha: 0.3,
                                      ),
                                    ),
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    for (final entry in group.entries)
                                      _ActivityRow(
                                        entry: entry,
                                        onTap: () => _openEntry(entry),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openEntry(_ActivityEntry entry) {
    Navigator.of(context).maybePop();
    openVideoAsReel(ref, videoId: entry.video.id, folderId: 'all');
  }

  List<_ActivityGroup> _groupEntries(List<_ActivityEntry> entries) {
    // Compare calendar days, not elapsed hours: a like from yesterday 23:00
    // is only two hours old at 01:00, but it still belongs to Yesterday. The
    // old duration-based check put it under Today until a full 24 hours had
    // passed.
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final buckets = <String, List<_ActivityEntry>>{};
    for (final entry in entries) {
      final at = entry.event.at;
      final day = DateTime(at.year, at.month, at.day);
      final days = today.difference(day).inDays;
      final label = switch (days) {
        <= 0 => 'Today',
        1 => 'Yesterday',
        < 7 => 'This Week',
        _ => 'Earlier',
      };
      buckets.putIfAbsent(label, () => []).add(entry);
    }
    const order = ['Today', 'Yesterday', 'This Week', 'Earlier'];
    return [
      for (final label in order)
        if (buckets[label]?.isNotEmpty ?? false)
          _ActivityGroup(
            label,
            [...buckets[label]!]
              ..sort((a, b) => b.event.at.compareTo(a.event.at)),
          ),
    ];
  }
}

class _ActivityHeader extends StatelessWidget {
  const _ActivityHeader({required this.onBack, required this.likedCount});

  final VoidCallback onBack;
  final int likedCount;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.surface.withValues(alpha: 0.95),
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
              semanticLabel: 'Go back to Home',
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
              child: Text('Activity', style: ReelVaultTypography.headlineMd),
            ),
            Text(
              '${formatCount(likedCount)} liked',
              style: ReelVaultTypography.monoSm.copyWith(color: tokens.accent),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityFilters extends StatelessWidget {
  const _ActivityFilters({required this.selected, required this.onSelect});

  final _ActivityFilter selected;
  final ValueChanged<_ActivityFilter> onSelect;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return SizedBox(
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: tokens.outlineVariant.withValues(alpha: 0.3),
            ),
          ),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(
            horizontal: ReelVaultTokens.gutterLg,
            vertical: ReelVaultTokens.gutterMd,
          ),
          child: Row(
            children: [
              for (final filter in _ActivityFilter.values) ...[
                if (filter != _ActivityFilter.values.first)
                  const SizedBox(width: ReelVaultTokens.gutterSm),
                Semantics(
                  button: true,
                  selected: filter == selected,
                  label: '${filter.label} activity',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelect(filter),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: ReelVaultTokens.gutterMd,
                        vertical: ReelVaultTokens.gutterXs,
                      ),
                      decoration: BoxDecoration(
                        color: filter == selected
                            ? tokens.accent
                            : tokens.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(
                          ReelVaultTokens.radiusFull,
                        ),
                      ),
                      child: Text(
                        filter.label,
                        style: ReelVaultTypography.labelMd.copyWith(
                          color: filter == selected
                              ? tokens.onAccent
                              : tokens.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.entry, required this.onTap});

  final _ActivityEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final event = entry.event;
    final badgeIcon = switch (event.kind) {
      InteractionKind.liked => MaterialSymbols.favoriteFilled,
      InteractionKind.saved => MaterialSymbols.bookmarkFilled,
      InteractionKind.tagged => MaterialSymbols.tag,
    };
    final badgeColor = switch (event.kind) {
      InteractionKind.liked => tokens.error,
      InteractionKind.saved || InteractionKind.tagged => tokens.accent,
    };
    final prefix = switch (event.kind) {
      InteractionKind.liked => 'You liked ',
      InteractionKind.saved => 'Saved ',
      InteractionKind.tagged => 'Tagged ',
    };
    final suffix = event.kind == InteractionKind.tagged
        ? ' on ${entry.video.fileName}'
        : entry.video.fileName;

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: '$prefix$suffix',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: ReelVaultTokens.gutterLg,
            vertical: ReelVaultTokens.gutterMd,
          ),
          child: Row(
            children: [
              SizedBox(
                width: 44,
                height: 44,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: tokens.outlineVariant.withValues(alpha: 0.6),
                        ),
                      ),
                      child: ClipOval(
                        child: MediaThumbnail(
                          image: entry.folderAvatar,
                          decodeSize: 132,
                        ),
                      ),
                    ),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: tokens.surface,
                        ),
                        child: Icon(badgeIcon, size: 14, color: badgeColor),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: ReelVaultTokens.gutterMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: prefix,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          if (event.tag != null)
                            TextSpan(
                              text: event.tag,
                              style: TextStyle(color: tokens.accent),
                            ),
                          TextSpan(text: suffix),
                        ],
                      ),
                      style: ReelVaultTypography.bodyMd,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatDateLabel(event.at)} · ${formatTimeLabel(event.at)}',
                      style: ReelVaultTypography.monoSm.copyWith(
                        color: tokens.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: ReelVaultTokens.gutterMd),
              Container(
                width: 44,
                height: 44,
                padding: const EdgeInsets.all(1),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(ReelVaultTokens.radiusMd),
                  border: Border.all(
                    color: tokens.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                    ReelVaultTokens.radiusMd - 1,
                  ),
                  child: MediaThumbnail(
                    image: entry.video.thumbnail,
                    decodeSize: 132,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _ActivityFilter {
  all('All'),
  liked('Liked'),
  saved('Saved'),
  tagged('Tagged');

  const _ActivityFilter(this.label);
  final String label;
}

class _ActivityEntry {
  const _ActivityEntry({
    required this.event,
    required this.video,
    required this.folderName,
    required this.folderAvatar,
  });

  final InteractionEvent event;
  final GalleryVideo video;
  final String folderName;
  final MediaImage folderAvatar;
}

class _ActivityGroup {
  const _ActivityGroup(this.label, this.entries);

  final String label;
  final List<_ActivityEntry> entries;
}
