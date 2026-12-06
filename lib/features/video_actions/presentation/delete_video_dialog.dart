import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/interactions_notifier.dart';
import 'package:my_reels/features/library/presentation/library_notifier.dart';
import 'package:my_reels/features/library/presentation/video_preload_cache.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:my_reels/features/video_actions/domain/video_action_models.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';
import 'package:photo_manager/photo_manager.dart';

enum ClipDeleteOutcome {
  /// The file is gone from the device gallery.
  deleted,

  /// The library is a demo (desktop) or the asset has no device file, so it
  /// could only be hidden from the feed.
  noDeviceFile,
  failed,
}

/// Permanently deletes [video] from the device gallery and rescans the library
/// so it disappears from every feed. Demo clips have no device file, so those
/// are only dropped from the feed.
Future<ClipDeleteOutcome> deleteClipFromDevice(
  WidgetRef ref,
  GalleryVideo video,
) async {
  if (video.entity == null) {
    ref.read(interactionsProvider.notifier).hide(video.id);
    await VideoPreloadCache.instance.forget(video.id);
    return ClipDeleteOutcome.noDeviceFile;
  }
  try {
    final deleted = await PhotoManager.editor.deleteWithIds([video.id]);
    if (deleted.isEmpty) return ClipDeleteOutcome.failed;
    await VideoPreloadCache.instance.forget(video.id);
    await ref.read(libraryProvider.notifier).load(force: true);
    return ClipDeleteOutcome.deleted;
  } catch (error) {
    debugPrint('deleteClipFromDevice: could not delete ${video.id} ($error)');
    return ClipDeleteOutcome.failed;
  }
}

/// Asks before removing the clip from the in-app feed. The device file stays.
Future<bool> showDeleteVideoDialog(
  BuildContext context, {
  required VideoFileInfo info,
}) {
  return _showDeleteDialog(
    context,
    info: info,
    title: 'Remove Video from My Reels?',
    message:
        '${info.fileName} will be hidden from your feed. The file stays in your device gallery.',
    actionLabel: 'Remove Video',
  );
}

/// Asks before deleting the file from device storage for good.
Future<bool> showDeleteFromDeviceDialog(
  BuildContext context, {
  required VideoFileInfo info,
}) {
  return _showDeleteDialog(
    context,
    info: info,
    title: 'Delete from Device?',
    message:
        '${info.fileName} will be removed from your device gallery. This cannot be undone.',
    actionLabel: 'Delete Permanently',
  );
}

Future<bool> _showDeleteDialog(
  BuildContext context, {
  required VideoFileInfo info,
  required String title,
  required String message,
  required String actionLabel,
}) async {
  final tokens = context.tokens;

  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierColor: tokens.surface.withValues(alpha: 0.75),
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: ReelVaultTokens.gutterXl,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: _DeleteVideoDialog(
          info: info,
          title: title,
          message: message,
          actionLabel: actionLabel,
        ),
      ),
    ),
  );

  return result ?? false;
}

class _DeleteVideoDialog extends StatelessWidget {
  const _DeleteVideoDialog({
    required this.info,
    required this.title,
    required this.message,
    required this.actionLabel,
  });

  final VideoFileInfo info;
  final String title;
  final String message;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return ClipRRect(
      borderRadius: BorderRadius.circular(ReelVaultTokens.radiusXl),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tokens.surfaceContainer.withValues(alpha: 0.95),
          border: Border.all(
            color: tokens.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                ReelVaultTokens.gutterXl,
                ReelVaultTokens.gutterXl,
                ReelVaultTokens.gutterXl,
                ReelVaultTokens.gutterLg,
              ),
              child: Column(
                children: [
                  SizedBox(
                    width: 64,
                    height: 64,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(
                              ReelVaultTokens.radiusLg,
                            ),
                            child: MediaThumbnail(
                              image: info.thumbnail,
                              fit: BoxFit.cover,
                              decodeSize: 192,
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(
                                  ReelVaultTokens.radiusLg,
                                ),
                                border: Border.all(
                                  color: tokens.outlineVariant.withValues(
                                    alpha: 0.6,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: ReelVaultTokens.gutterXs,
                          bottom: ReelVaultTokens.gutterXs,
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: tokens.surface.withValues(alpha: 0.85),
                            ),
                            child: Icon(
                              MaterialSymbols.delete,
                              size: 15,
                              color: tokens.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: ReelVaultTokens.gutterMd),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: ReelVaultTypography.titleLg,
                  ),
                  const SizedBox(height: ReelVaultTokens.gutterXs),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: ReelVaultTypography.bodyMd.copyWith(
                      color: tokens.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: tokens.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _DialogAction(
                    label: actionLabel,
                    color: tokens.error,
                    onTap: () => Navigator.of(context).pop(true),
                  ),
                  Divider(
                    height: 1,
                    color: tokens.outlineVariant.withValues(alpha: 0.5),
                  ),
                  _DialogAction(
                    label: 'Cancel',
                    color: tokens.onSurface,
                    onTap: () => Navigator.of(context).pop(false),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogAction extends StatelessWidget {
  const _DialogAction({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: ReelVaultTokens.gutterLg,
            vertical: ReelVaultTokens.gutterMd,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: ReelVaultTypography.labelLg.copyWith(color: color),
          ),
        ),
      ),
    );
  }
}
