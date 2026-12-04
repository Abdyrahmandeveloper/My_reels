import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:my_reels/core/widgets/my_reels_sheet.dart';
import 'package:my_reels/core/widgets/pressable_scale.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:my_reels/features/video_actions/domain/video_action_models.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

Future<void> showVideoDetailsSheet(
  BuildContext context, {
  required VideoFileInfo info,
}) {
  return showMyReelsSheet<void>(
    context,
    builder: (_) => _VideoDetailsSheet(info: info),
  );
}

class _VideoDetailsSheet extends StatefulWidget {
  const _VideoDetailsSheet({required this.info});

  final VideoFileInfo info;

  @override
  State<_VideoDetailsSheet> createState() => _VideoDetailsSheetState();
}

class _VideoDetailsSheetState extends State<_VideoDetailsSheet> {
  bool _copied = false;

  Future<void> _copyPath() async {
    await Clipboard.setData(ClipboardData(text: widget.info.devicePath));
    if (!mounted) return;
    setState(() => _copied = true);
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;
    setState(() => _copied = false);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final info = widget.info;

    return MyReelsSheet(
      children: [
        const MyReelsSheetGrabber(),
        MyReelsSheetHeader(
          title: 'Video Details',
          onClose: () => Navigator.of(context).maybePop(),
        ),
        Container(
          padding: const EdgeInsets.all(ReelVaultTokens.gutterMd),
          decoration: BoxDecoration(
            color: tokens.surfaceContainerHigh.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(ReelVaultTokens.radiusLg),
            border: Border.all(
              color: tokens.outlineVariant.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(ReelVaultTokens.radiusMd),
                child: MediaThumbnail(
                  image: info.thumbnail,
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                  decodeSize: 168,
                ),
              ),
              const SizedBox(width: ReelVaultTokens.gutterMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      info.fileName,
                      style: ReelVaultTypography.titleMd,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: ReelVaultTokens.gutterXs),
                    Text(
                      info.metaLabel,
                      style: ReelVaultTypography.monoSm.copyWith(
                        color: tokens.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _SpecCard(label: 'Resolution', value: info.resolution),
                ),
                const SizedBox(width: ReelVaultTokens.gutterSm),
                Expanded(
                  child: _SpecCard(label: 'Orientation', value: info.frameRate),
                ),
              ],
            ),
            const SizedBox(height: ReelVaultTokens.gutterSm),
            Row(
              children: [
                Expanded(
                  child: _SpecCard(label: 'Source', value: info.codec),
                ),
                const SizedBox(width: ReelVaultTokens.gutterSm),
                Expanded(
                  child: _SpecCard(label: 'File Size', value: info.sizeLabel),
                ),
              ],
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(ReelVaultTokens.gutterMd),
          decoration: BoxDecoration(
            color: tokens.surfaceContainerHigh.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(ReelVaultTokens.radiusLg),
            border: Border.all(
              color: tokens.outlineVariant.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Folder Path',
                      style: ReelVaultTypography.labelSm.copyWith(
                        color: tokens.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: ReelVaultTokens.gutterXs),
                    Text(
                      info.devicePath,
                      style: ReelVaultTypography.monoSm,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: ReelVaultTokens.gutterMd),
              PressableScale(
                onTap: _copyPath,
                semanticLabel: 'Copy file path',
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: ReelVaultTokens.gutterMd,
                    vertical: ReelVaultTokens.gutterXs,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(
                      ReelVaultTokens.radiusFull,
                    ),
                    border: Border.all(
                      color: tokens.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    _copied ? 'Copied' : 'Copy',
                    style: ReelVaultTypography.labelSm.copyWith(
                      color: _copied ? tokens.accent : tokens.onSurface,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Search Tags',
              style: ReelVaultTypography.labelMd.copyWith(
                color: tokens.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: ReelVaultTokens.gutterSm),
            Wrap(
              spacing: ReelVaultTokens.gutterXs,
              runSpacing: ReelVaultTokens.gutterXs,
              children: [
                for (final tag in info.tags)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: ReelVaultTokens.gutterMd,
                      vertical: ReelVaultTokens.gutterXs,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.accent.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(
                        ReelVaultTokens.radiusFull,
                      ),
                      border: Border.all(
                        color: tokens.accent.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      tag,
                      style: ReelVaultTypography.labelMd.copyWith(
                        color: tokens.accent,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _SpecCard extends StatelessWidget {
  const _SpecCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      padding: const EdgeInsets.all(ReelVaultTokens.gutterMd),
      decoration: BoxDecoration(
        color: tokens.surfaceContainerHigh.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(ReelVaultTokens.radiusLg),
        border: Border.all(color: tokens.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: ReelVaultTypography.labelSm.copyWith(
              color: tokens.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: ReelVaultTokens.gutterXs),
          Text(value, style: ReelVaultTypography.monoSm),
        ],
      ),
    );
  }
}
