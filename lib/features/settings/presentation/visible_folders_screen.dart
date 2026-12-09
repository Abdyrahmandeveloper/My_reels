import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/core/widgets/my_reels_switch.dart';
import 'package:my_reels/core/widgets/pressable_scale.dart';
import 'package:my_reels/features/folders/presentation/folder_cover_notifier.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/library_notifier.dart';
import 'package:my_reels/features/library/presentation/library_prefs_notifier.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class VisibleFoldersScreen extends ConsumerStatefulWidget {
  const VisibleFoldersScreen({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 240),
        reverseTransitionDuration: const Duration(milliseconds: 160),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const VisibleFoldersScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  ConsumerState<VisibleFoldersScreen> createState() =>
      _VisibleFoldersScreenState();
}

class _VisibleFoldersScreenState extends ConsumerState<VisibleFoldersScreen> {
  bool _rescanning = false;

  Future<void> _rescan() async {
    if (_rescanning) return;
    setState(() => _rescanning = true);
    await ref.read(libraryProvider.notifier).load(force: true);
    if (!mounted) return;
    setState(() => _rescanning = false);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final library = ref.watch(libraryProvider.select((s) => s.library));
    final prefs = ref.watch(libraryPrefsProvider);
    final folders =
        library?.folders
            .where((folder) => !folder.isAll && !folder.isLiked)
            .toList() ??
        const <GalleryFolder>[];
    final visibleCount = folders
        .where((folder) => prefs.isVisible(folder.id))
        .length;
    final covers = library == null
        ? const <String, MediaImage>{}
        : resolvedFolderCovers(
            library,
            ref.watch(folderCoverProvider).coverByFolder,
          );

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
                  _VisibleFoldersHeader(
                    countLabel: '$visibleCount / ${folders.length}',
                    onBack: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.only(
                        bottom: ReelVaultTokens.section,
                      ),
                      children: [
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
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: ReelVaultTokens.gutterLg,
                              vertical: ReelVaultTokens.gutterMd,
                            ),
                            child: Text(
                              "Hidden folders stay on your device but won't appear in Folders or Stories.",
                              style: ReelVaultTypography.bodyMd.copyWith(
                                color: tokens.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            ReelVaultTokens.gutterLg,
                            ReelVaultTokens.gutterMd,
                            ReelVaultTokens.gutterLg,
                            ReelVaultTokens.gutterXs,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Device Albums',
                                style: ReelVaultTypography.labelMd.copyWith(
                                  color: tokens.onSurfaceVariant,
                                ),
                              ),
                              PressableScale(
                                onTap: () => ref
                                    .read(libraryPrefsProvider.notifier)
                                    .showAll(),
                                semanticLabel: 'Show All folders',
                                child: Text(
                                  'Show All',
                                  style: ReelVaultTypography.labelMd.copyWith(
                                    color: tokens.accent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (folders.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(
                              ReelVaultTokens.section,
                            ),
                            child: Center(
                              child: Text(
                                'No device albums found.',
                                style: ReelVaultTypography.bodyMd.copyWith(
                                  color: tokens.onSurfaceVariant,
                                ),
                              ),
                            ),
                          )
                        else
                          for (final folder in folders)
                            _FolderVisibilityRow(
                              folder: folder,
                              cover: covers[folder.id],
                              isVisible: prefs.isVisible(folder.id),
                              onChanged: () => ref
                                  .read(libraryPrefsProvider.notifier)
                                  .toggleFolder(folder.id),
                            ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                color: tokens.outlineVariant.withValues(
                                  alpha: 0.3,
                                ),
                              ),
                            ),
                          ),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _rescan,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: ReelVaultTokens.gutterLg,
                                vertical: ReelVaultTokens.gutterMd,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _rescanning
                                        ? MaterialSymbols.sync
                                        : MaterialSymbols.refresh,
                                    size: 22,
                                    color: tokens.accent,
                                  ),
                                  const SizedBox(
                                    width: ReelVaultTokens.gutterMd,
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Text(
                                          'Scan for New Folders',
                                          style: ReelVaultTypography.titleMd,
                                        ),
                                        Text(
                                          _rescanning
                                              ? 'Scanning device…'
                                              : 'Last scanned ${relativeDateLabel(library?.scannedAt ?? DateTime.now())}',
                                          style: ReelVaultTypography.labelSm
                                              .copyWith(
                                                color: tokens.onSurfaceVariant,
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

class _VisibleFoldersHeader extends StatelessWidget {
  const _VisibleFoldersHeader({required this.countLabel, required this.onBack});

  final String countLabel;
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
              semanticLabel: 'Go back to Settings',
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
                'Visible Folders',
                style: ReelVaultTypography.headlineMd,
              ),
            ),
            Text(
              countLabel,
              style: ReelVaultTypography.monoSm.copyWith(color: tokens.accent),
            ),
          ],
        ),
      ),
    );
  }
}

class _FolderVisibilityRow extends StatelessWidget {
  const _FolderVisibilityRow({
    required this.folder,
    required this.cover,
    required this.isVisible,
    required this.onChanged,
  });

  final GalleryFolder folder;

  /// The cover the user picked for this folder, when there is one.
  final MediaImage? cover;
  final bool isVisible;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ReelVaultTokens.gutterLg,
        vertical: ReelVaultTokens.gutterMd,
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(ReelVaultTokens.radiusMd),
            child: (cover ?? folder.cover?.thumbnail) != null
                ? MediaThumbnail(
                    image: (cover ?? folder.cover!.thumbnail),
                    width: 44,
                    height: 44,
                    decodeSize: 132,
                  )
                : Container(
                    width: 44,
                    height: 44,
                    color: tokens.surfaceContainerHigh,
                    child: Icon(
                      MaterialSymbols.folderOff,
                      size: 22,
                      color: tokens.onSurfaceVariant,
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
                  folder.name,
                  style: ReelVaultTypography.titleMd,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${folder.path} · ${folder.statsLabel}',
                  style: ReelVaultTypography.monoSm.copyWith(
                    color: tokens.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: ReelVaultTokens.gutterMd),
          MyReelsSwitch(
            value: isVisible,
            semanticLabel: 'Show ${folder.name} folder',
            onChanged: (_) => onChanged(),
          ),
        ],
      ),
    );
  }
}
