import 'package:flutter/material.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/core/widgets/my_reels_sheet.dart';
import 'package:my_reels/core/widgets/pressable_scale.dart';
import 'package:my_reels/features/video_actions/domain/video_action_models.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

Future<List<String>?> showTagVideoSheet(
  BuildContext context, {
  required VideoFileInfo info,
}) {
  return showMyReelsSheet<List<String>>(
    context,
    builder: (_) => _TagVideoSheet(info: info),
  );
}

class _TagVideoSheet extends StatefulWidget {
  const _TagVideoSheet({required this.info});

  final VideoFileInfo info;

  @override
  State<_TagVideoSheet> createState() => _TagVideoSheetState();
}

class _TagVideoSheetState extends State<_TagVideoSheet> {
  static const List<String> _recentTags = [
    '#travel',
    '#sunset',
    '#family',
    '#night',
  ];

  late final TextEditingController _controller;
  late final List<String> _tags;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _tags = List<String>.of(widget.info.tags);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _addTag(String raw) {
    final clean = raw
        .trim()
        .replaceAll(RegExp(r'^#+'), '')
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), '');
    if (clean.isEmpty) return;
    final tag = '#$clean';
    if (_tags.contains(tag)) return;
    setState(() => _tags.add(tag));
  }

  void _removeTag(String tag) {
    setState(() => _tags.remove(tag));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final info = widget.info;

    return MyReelsSheet(
      children: [
        const MyReelsSheetGrabber(),
        MyReelsSheetHeader(
          title: 'Add Search Tags',
          subtitle: "Tag this clip with #hashtags so it's easy to find later",
          onClose: () => Navigator.of(context).maybePop(),
        ),
        SheetCurrentFileCard(
          thumbnail: info.thumbnail,
          title: info.fileName,
          subtitle:
              '${info.folderName} · ${info.durationLabel} · ${info.dateLabel}',
        ),
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: ReelVaultTokens.gutterMd,
                  vertical: ReelVaultTokens.gutterSm,
                ),
                decoration: BoxDecoration(
                  color: tokens.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(ReelVaultTokens.radiusLg),
                  border: Border.all(
                    color: tokens.outlineVariant.withValues(alpha: 0.6),
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      '#',
                      style: ReelVaultTypography.titleMd.copyWith(
                        fontFamily: 'SplineSansMono',
                        color: tokens.accent,
                      ),
                    ),
                    const SizedBox(width: ReelVaultTokens.gutterXs),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        cursorColor: tokens.accent,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (value) {
                          _addTag(value);
                          _controller.clear();
                        },
                        style: ReelVaultTypography.bodyMd,
                        decoration: InputDecoration(
                          isCollapsed: true,
                          border: InputBorder.none,
                          hintText: 'bigsur, sunset, roadtrip...',
                          hintStyle: ReelVaultTypography.bodyMd.copyWith(
                            color: tokens.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: ReelVaultTokens.gutterSm),
            PressableScale(
              onTap: () {
                _addTag(_controller.text);
                _controller.clear();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: ReelVaultTokens.gutterLg,
                  vertical: ReelVaultTokens.gutterSm,
                ),
                decoration: BoxDecoration(
                  color: tokens.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(ReelVaultTokens.radiusLg),
                  border: Border.all(
                    color: tokens.outlineVariant.withValues(alpha: 0.6),
                  ),
                ),
                child: const Text('Add', style: ReelVaultTypography.labelLg),
              ),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Active on this video',
              style: ReelVaultTypography.labelMd.copyWith(
                color: tokens.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: ReelVaultTokens.gutterSm),
            Wrap(
              spacing: ReelVaultTokens.gutterSm,
              runSpacing: ReelVaultTokens.gutterXs,
              children: [
                for (final tag in _tags)
                  _ActiveTagChip(tag: tag, onRemove: () => _removeTag(tag)),
              ],
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recent tags',
              style: ReelVaultTypography.labelMd.copyWith(
                color: tokens.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: ReelVaultTokens.gutterSm),
            Wrap(
              spacing: ReelVaultTokens.gutterSm,
              runSpacing: ReelVaultTokens.gutterXs,
              children: [
                for (final tag in _recentTags)
                  PressableScale(
                    onTap: () => _addTag(tag),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: ReelVaultTokens.gutterMd,
                        vertical: ReelVaultTokens.gutterXs,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(
                          ReelVaultTokens.radiusFull,
                        ),
                        border: Border.all(
                          color: tokens.outlineVariant.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        '+ $tag',
                        style: ReelVaultTypography.labelMd.copyWith(
                          color: tokens.onSurface,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
        PressableScale(
          onTap: () => Navigator.of(context).pop(List<String>.of(_tags)),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: ReelVaultTokens.gutterXl,
              vertical: ReelVaultTokens.gutterMd,
            ),
            decoration: BoxDecoration(
              color: tokens.accent,
              borderRadius: BorderRadius.circular(ReelVaultTokens.radiusFull),
            ),
            child: Text(
              'Save Tags',
              textAlign: TextAlign.center,
              style: ReelVaultTypography.labelLg.copyWith(
                color: tokens.onAccent,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ActiveTagChip extends StatelessWidget {
  const _ActiveTagChip({required this.tag, required this.onRemove});

  final String tag;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: ReelVaultTokens.gutterMd,
        vertical: ReelVaultTokens.gutterXs,
      ),
      decoration: BoxDecoration(
        color: tokens.accent.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(ReelVaultTokens.radiusFull),
        border: Border.all(color: tokens.accent.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            tag,
            style: ReelVaultTypography.labelMd.copyWith(color: tokens.accent),
          ),
          const SizedBox(width: ReelVaultTokens.gutterXs),
          PressableScale(
            onTap: onRemove,
            semanticLabel: 'Remove $tag',
            scale: 0.9,
            child: Icon(MaterialSymbols.close, size: 15, color: tokens.accent),
          ),
        ],
      ),
    );
  }
}
