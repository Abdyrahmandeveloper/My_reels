import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/core/widgets/my_reels_sheet.dart';
import 'package:my_reels/core/widgets/pressable_scale.dart';
import 'package:my_reels/features/folders/presentation/folder_cover_notifier.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';
import 'package:photo_manager/photo_manager.dart';

enum _CoverSource { clips, photos }

/// Picks the picture a folder shows as its avatar.
///
/// The user can choose one of the folder's own clips, or any photo from the
/// device gallery. A photo is not part of the folder, so it is stored as a
/// photo id and shown on every screen that draws the folder.
class FolderCoverSheet extends ConsumerStatefulWidget {
  const FolderCoverSheet({
    super.key,
    required this.folderId,
    required this.folderName,
    required this.clips,
  });

  final String folderId;
  final String folderName;
  final List<GalleryVideo> clips;

  @override
  ConsumerState<FolderCoverSheet> createState() => _FolderCoverSheetState();
}

class _FolderCoverSheetState extends ConsumerState<FolderCoverSheet> {
  _CoverSource _source = _CoverSource.clips;
  Future<List<AssetEntity>>? _photos;

  void _openPhotos() {
    if (_source == _CoverSource.photos) return;
    setState(() {
      _source = _CoverSource.photos;
      _photos ??= _loadPhotos();
    });
  }

  void _openClips() {
    if (_source == _CoverSource.clips) return;
    setState(() => _source = _CoverSource.clips);
  }

  /// Newest photos of the whole gallery. Photos are only on phones, so a
  /// desktop run (or a denied permission) simply shows no photos.
  static Future<List<AssetEntity>> _loadPhotos() async {
    try {
      await PhotoManager.requestPermissionExtend(
        requestOption: const PermissionRequestOption(
          androidPermission: AndroidPermission(
            type: RequestType.image,
            mediaLocation: false,
          ),
        ),
      );
      final paths = await PhotoManager.getAssetPathList(
        type: RequestType.image,
        onlyAll: true,
        hasAll: true,
        filterOption: FilterOptionGroup(
          orders: const [
            OrderOption(type: OrderOptionType.createDate, asc: false),
          ],
        ),
      );
      if (paths.isEmpty) return const [];
      final all = paths.firstWhere(
        (path) => path.isAll,
        orElse: () => paths.first,
      );
      return all.getAssetListPaged(page: 0, size: 60);
    } catch (_) {
      return const [];
    }
  }

  Future<void> _openSettings() async {
    try {
      await PhotoManager.openSetting();
    } catch (_) {
      // Settings are unavailable on desktop.
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final covers = ref.watch(folderCoverProvider);
    final selectedVideoId = covers.videoIdFor(widget.folderId);
    final selectedImageId = covers.imageIdFor(widget.folderId);

    return MyReelsSheet(
      children: [
        const MyReelsSheetGrabber(),
        MyReelsSheetHeader(
          title: 'Folder cover',
          subtitle: 'Pick a clip or a photo for ${widget.folderName}',
          onClose: () => Navigator.of(context).maybePop(),
        ),
        _SourceTabs(
          source: _source,
          onClips: widget.clips.isEmpty ? null : _openClips,
          onPhotos: _openPhotos,
        ),
        if (_source == _CoverSource.clips)
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.clips.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: ReelVaultTokens.gutterXs,
              mainAxisSpacing: ReelVaultTokens.gutterXs,
              childAspectRatio: 9 / 16,
            ),
            itemBuilder: (context, index) {
              final video = widget.clips[index];
              return _CoverChoiceTile(
                image: video.thumbnail,
                label: video.durationLabel,
                selected: video.id == selectedVideoId,
                semanticLabel: video.id == selectedVideoId
                    ? '${video.fileName}, current cover'
                    : 'Use ${video.fileName} as cover',
                onTap: () {
                  ref
                      .read(folderCoverProvider.notifier)
                      .setCover(widget.folderId, video.id);
                  Navigator.of(context).maybePop();
                },
              );
            },
          )
        else
          FutureBuilder<List<AssetEntity>>(
            future: _photos,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const SizedBox(
                  height: 160,
                  child: Center(
                    child: SizedBox(
                      width: 26,
                      height: 26,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                );
              }
              final photos = snapshot.data ?? const <AssetEntity>[];
              if (photos.isEmpty) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'No photos found. My Reels can only show photos that '
                      'this app is allowed to read.',
                      style: ReelVaultTypography.bodyMd.copyWith(
                        color: tokens.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: ReelVaultTokens.gutterMd),
                    PressableScale(
                      onTap: _openSettings,
                      semanticLabel: 'Open device settings for photo access',
                      child: Container(
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: tokens.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(
                            ReelVaultTokens.radiusLg,
                          ),
                          border: Border.all(
                            color: tokens.outlineVariant.withValues(
                              alpha: 0.5,
                            ),
                          ),
                        ),
                        child: Text(
                          'Open photo settings',
                          style: ReelVaultTypography.labelLg.copyWith(
                            color: tokens.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: photos.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: ReelVaultTokens.gutterXs,
                  mainAxisSpacing: ReelVaultTokens.gutterXs,
                  childAspectRatio: 1,
                ),
                itemBuilder: (context, index) {
                  final photo = photos[index];
                  final selected = photo.id == selectedImageId;
                  return _CoverChoiceTile(
                    image: MediaImage.device(photo),
                    selected: selected,
                    semanticLabel: selected
                        ? 'This photo is the cover'
                        : 'Use this photo as cover',
                    onTap: () {
                      ref
                          .read(folderCoverProvider.notifier)
                          .setImageCover(widget.folderId, photo);
                      Navigator.of(context).maybePop();
                    },
                  );
                },
              );
            },
          ),
        if (covers.hasCover(widget.folderId))
          PressableScale(
            onTap: () {
              ref.read(folderCoverProvider.notifier).clearCover(widget.folderId);
              Navigator.of(context).maybePop();
            },
            semanticLabel: 'Use the newest clip as cover',
            child: Container(
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: tokens.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(ReelVaultTokens.radiusLg),
                border: Border.all(
                  color: tokens.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
              child: Text(
                'Use the newest clip',
                style: ReelVaultTypography.labelLg.copyWith(
                  color: tokens.onSurface,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SourceTabs extends StatelessWidget {
  const _SourceTabs({
    required this.source,
    required this.onClips,
    required this.onPhotos,
  });

  final _CoverSource source;
  final VoidCallback? onClips;
  final VoidCallback onPhotos;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    Widget tab({
      required String label,
      required IconData icon,
      required bool selected,
      required VoidCallback? onTap,
    }) {
      return Expanded(
        child: PressableScale(
          onTap: onTap,
          semanticLabel: label,
          child: Container(
            height: 40,
            decoration: BoxDecoration(
              color: selected ? tokens.accent : tokens.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(ReelVaultTokens.radiusLg),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: selected ? tokens.onAccent : tokens.onSurface,
                ),
                const SizedBox(width: ReelVaultTokens.gutterXs),
                Text(
                  label,
                  style: ReelVaultTypography.labelLg.copyWith(
                    color: selected ? tokens.onAccent : tokens.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        tab(
          label: 'Clips',
          icon: MaterialSymbols.movie,
          selected: source == _CoverSource.clips,
          onTap: onClips,
        ),
        const SizedBox(width: ReelVaultTokens.gutterSm),
        tab(
          label: 'Photos',
          icon: MaterialSymbols.photoCamera,
          selected: source == _CoverSource.photos,
          onTap: onPhotos,
        ),
      ],
    );
  }
}

/// One picture the user can pick as the folder cover.
class _CoverChoiceTile extends StatelessWidget {
  const _CoverChoiceTile({
    required this.image,
    required this.selected,
    required this.semanticLabel,
    required this.onTap,
    this.label,
  });

  final MediaImage image;
  final bool selected;
  final String semanticLabel;
  final VoidCallback onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(ReelVaultTokens.radiusSm),
            border: Border.all(
              color: selected ? tokens.accent : Colors.transparent,
              width: 2,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(ReelVaultTokens.radiusSm),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: tokens.surfaceContainer,
                  child: MediaThumbnail(image: image, decodeSize: 320),
                ),
                if (selected)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tokens.accent,
                      ),
                      child: Icon(
                        MaterialSymbols.checkCircleFilled,
                        size: 16,
                        color: tokens.onAccent,
                      ),
                    ),
                  ),
                if (label != null)
                  Positioned(
                    left: ReelVaultTokens.gutterXs,
                    bottom: ReelVaultTokens.gutterXs,
                    child: Text(label!, style: ReelVaultTypography.monoSm),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
