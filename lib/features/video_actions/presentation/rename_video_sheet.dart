import 'package:flutter/material.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/core/widgets/my_reels_sheet.dart';
import 'package:my_reels/core/widgets/pressable_scale.dart';
import 'package:my_reels/features/video_actions/domain/video_action_models.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

Future<String?> showRenameVideoSheet(
  BuildContext context, {
  required VideoFileInfo info,
}) {
  return showMyReelsSheet<String>(
    context,
    builder: (_) => _RenameVideoSheet(info: info),
  );
}

class _RenameVideoSheet extends StatefulWidget {
  const _RenameVideoSheet({required this.info});

  final VideoFileInfo info;

  @override
  State<_RenameVideoSheet> createState() => _RenameVideoSheetState();
}

class _RenameVideoSheetState extends State<_RenameVideoSheet> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.info.nameWithoutExtension)
      ..selection = TextSelection(
        baseOffset: widget.info.nameWithoutExtension.length,
        extentOffset: widget.info.nameWithoutExtension.length,
      );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
  }

  void _save() {
    final trimmed = _controller.text.trim();
    final name = trimmed.isEmpty ? widget.info.nameWithoutExtension : trimmed;
    Navigator.of(context).pop('$name${widget.info.extension}');
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final info = widget.info;

    return MyReelsSheet(
      children: [
        const MyReelsSheetGrabber(),
        MyReelsSheetHeader(
          title: 'Rename File',
          subtitle: 'Update the clip filename in ${info.folderPath}',
          onClose: () => Navigator.of(context).maybePop(),
        ),
        SheetCurrentFileCard(
          thumbnail: info.thumbnail,
          title: 'Current: ${info.fileName}',
          subtitle: '${info.sizeLabel} · ${info.durationLabel}',
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'New filename',
              style: ReelVaultTypography.labelMd.copyWith(
                color: tokens.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: ReelVaultTokens.gutterXs),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: ReelVaultTokens.gutterMd,
                vertical: ReelVaultTokens.gutterSm,
              ),
              decoration: BoxDecoration(
                color: tokens.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(ReelVaultTokens.radiusLg),
                border: Border.all(color: tokens.accent.withValues(alpha: 0.7)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      cursorColor: tokens.accent,
                      onSubmitted: (_) => _save(),
                      style: ReelVaultTypography.bodyMd,
                      decoration: InputDecoration(
                        isCollapsed: true,
                        border: InputBorder.none,
                        hintText: 'Enter a filename',
                        hintStyle: ReelVaultTypography.bodyMd.copyWith(
                          color: tokens.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  PressableScale(
                    onTap: _clear,
                    semanticLabel: 'Clear filename',
                    scale: 0.9,
                    child: Icon(
                      MaterialSymbols.cancel,
                      size: 18,
                      color: tokens.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: ReelVaultTokens.gutterSm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: ReelVaultTokens.gutterSm,
                      vertical: ReelVaultTokens.gutterXs,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(
                        ReelVaultTokens.radiusSm,
                      ),
                    ),
                    child: Text(
                      info.extension.isEmpty ? '.mp4' : info.extension,
                      style: ReelVaultTypography.monoSm.copyWith(
                        color: tokens.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: _SheetButton(
                label: 'Cancel',
                background: tokens.surfaceContainerHigh,
                foreground: tokens.onSurface,
                borderColor: tokens.outlineVariant.withValues(alpha: 0.6),
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ),
            const SizedBox(width: ReelVaultTokens.gutterSm),
            Expanded(
              child: _SheetButton(
                label: 'Save Name',
                background: tokens.accent,
                foreground: tokens.onAccent,
                onTap: _save,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SheetButton extends StatelessWidget {
  const _SheetButton({
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
    this.borderColor,
  });

  final String label;
  final Color background;
  final Color foreground;
  final Color? borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: ReelVaultTokens.gutterLg,
          vertical: ReelVaultTokens.gutterMd,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(ReelVaultTokens.radiusFull),
          border: borderColor == null ? null : Border.all(color: borderColor!),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: ReelVaultTypography.labelLg.copyWith(color: foreground),
        ),
      ),
    );
  }
}
