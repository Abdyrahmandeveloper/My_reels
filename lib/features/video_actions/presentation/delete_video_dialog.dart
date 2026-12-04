import 'package:flutter/material.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:my_reels/features/video_actions/domain/video_action_models.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

Future<bool> showDeleteVideoDialog(
  BuildContext context, {
  required VideoFileInfo info,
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
        child: _DeleteVideoDialog(info: info),
      ),
    ),
  );

  return result ?? false;
}

class _DeleteVideoDialog extends StatelessWidget {
  const _DeleteVideoDialog({required this.info});

  final VideoFileInfo info;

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
                  const Text(
                    'Remove Video from My Reels?',
                    textAlign: TextAlign.center,
                    style: ReelVaultTypography.titleLg,
                  ),
                  const SizedBox(height: ReelVaultTokens.gutterXs),
                  Text(
                    '${info.fileName} will be hidden from your feed. The file stays in your device gallery.',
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
                    label: 'Remove Video',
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
