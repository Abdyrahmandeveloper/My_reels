import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/features/library/presentation/playback_prefs_notifier.dart';
import 'package:my_reels/core/widgets/my_reels_sheet.dart';
import 'package:my_reels/core/widgets/pressable_scale.dart';
import 'package:my_reels/features/video_actions/domain/video_action_models.dart';
import 'package:my_reels/features/video_actions/presentation/delete_video_dialog.dart';
import 'package:my_reels/features/video_actions/presentation/rename_video_sheet.dart';
import 'package:my_reels/features/video_actions/presentation/video_details_sheet.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

Future<void> showReelsMoreOptionsSheet(
  BuildContext context, {
  required VideoFileInfo info,
  ValueChanged<bool>? onToggleSave,
  ValueChanged<String>? onRenamed,
  Future<void> Function()? onDeleted,
  VoidCallback? onShare,
}) {
  return showMyReelsSheet<void>(
    context,
    builder: (_) => _ReelsMoreOptionsSheet(
      info: info,
      onToggleSave: onToggleSave,
      onRenamed: onRenamed,
      onDeleted: onDeleted,
      onShare: onShare,
    ),
  );
}

class _ReelsMoreOptionsSheet extends ConsumerStatefulWidget {
  const _ReelsMoreOptionsSheet({
    required this.info,
    this.onToggleSave,
    this.onRenamed,
    this.onDeleted,
    this.onShare,
  });

  final VideoFileInfo info;
  final ValueChanged<bool>? onToggleSave;
  final ValueChanged<String>? onRenamed;
  final Future<void> Function()? onDeleted;
  final VoidCallback? onShare;

  @override
  ConsumerState<_ReelsMoreOptionsSheet> createState() =>
      _ReelsMoreOptionsSheetState();
}

class _ReelsMoreOptionsSheetState
    extends ConsumerState<_ReelsMoreOptionsSheet> {
  late bool _saved;

  @override
  void initState() {
    super.initState();
    _saved = widget.info.isSaved;
  }

  void _toggleSave() {
    setState(() => _saved = !_saved);
    widget.onToggleSave?.call(_saved);
  }

  Future<void> _openRename() async {
    final name = await showRenameVideoSheet(context, info: widget.info);
    if (!mounted || name == null) return;
    widget.onRenamed?.call(name);
    Navigator.of(context).maybePop();
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDeleteFromDeviceDialog(
      context,
      info: widget.info,
    );
    if (!mounted || !confirmed) return;
    // The caller owns the device deletion, so wait for it before closing the
    // sheet: the clip has to be gone from disk when the sheet disappears.
    await widget.onDeleted?.call();
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final playback = ref.watch(playbackPrefsProvider);

    return MyReelsSheet(
      children: [
        const MyReelsSheetGrabber(),
        Row(
          children: [
            Expanded(
              child: _QuickActionCard(
                icon: _saved
                    ? MaterialSymbols.bookmarkFilled
                    : MaterialSymbols.bookmark,
                iconColor: _saved ? tokens.accent : tokens.onSurface,
                label: 'Save',
                onTap: _toggleSave,
              ),
            ),
            const SizedBox(width: ReelVaultTokens.gutterSm),
            Expanded(
              child: _QuickActionCard(
                icon: MaterialSymbols.share,
                label: 'Share',
                onTap: () {
                  Navigator.of(context).maybePop();
                  widget.onShare?.call();
                },
              ),
            ),
            const SizedBox(width: ReelVaultTokens.gutterSm),
            Expanded(
              child: _QuickActionCard(
                icon: MaterialSymbols.info,
                label: 'Info',
                onTap: () => showVideoDetailsSheet(context, info: widget.info),
              ),
            ),
          ],
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(ReelVaultTokens.radiusLg),
          child: Container(
            decoration: BoxDecoration(
              color: tokens.surfaceContainerHigh.withValues(alpha: 0.8),
              border: Border.all(
                color: tokens.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Column(
              children: [
                _OptionRow(
                  icon: MaterialSymbols.speed,
                  title: 'Playback Speed',
                  subtitle: 'Applies to the clip playing now',
                  trailing: Text(
                    playback.speedLabel,
                    style: ReelVaultTypography.monoSm.copyWith(
                      color: tokens.accent,
                    ),
                  ),
                  // Writes straight to the player preference, so the video
                  // behind the sheet changes speed on the same tap instead of
                  // waiting for the next clip.
                  onTap: () =>
                      ref.read(playbackPrefsProvider.notifier).cycleSpeed(),
                ),
                _OptionDivider(tokens: tokens),
                _OptionRow(
                  icon: MaterialSymbols.repeat,
                  title: 'Loop Video',
                  subtitle: playback.loop
                      ? 'Restarts automatically'
                      : 'Stops on the last frame',
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: ReelVaultTokens.gutterSm,
                      vertical: ReelVaultTokens.gutterXs,
                    ),
                    decoration: BoxDecoration(
                      color: playback.loop
                          ? tokens.accent.withValues(alpha: 0.2)
                          : tokens.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(
                        ReelVaultTokens.radiusFull,
                      ),
                    ),
                    child: Text(
                      playback.loop ? 'ON' : 'OFF',
                      style: ReelVaultTypography.monoSm.copyWith(
                        color: playback.loop
                            ? tokens.accent
                            : tokens.onSurfaceVariant,
                      ),
                    ),
                  ),
                  onTap: () =>
                      ref.read(playbackPrefsProvider.notifier).toggleLoop(),
                ),
                _OptionDivider(tokens: tokens),
                _OptionRow(
                  icon: MaterialSymbols.edit,
                  title: 'Rename File',
                  trailing: Icon(
                    MaterialSymbols.chevronRight,
                    size: 18,
                    color: tokens.onSurfaceVariant,
                  ),
                  onTap: _openRename,
                ),
              ],
            ),
          ),
        ),
        PressableScale(
          onTap: _confirmDelete,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: ReelVaultTokens.gutterLg,
              vertical: ReelVaultTokens.gutterMd,
            ),
            decoration: BoxDecoration(
              color: tokens.surfaceContainerHigh.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(ReelVaultTokens.radiusLg),
              border: Border.all(color: tokens.error.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                Icon(MaterialSymbols.delete, size: 22, color: tokens.error),
                const SizedBox(width: ReelVaultTokens.gutterMd),
                Text(
                  'Delete from Device',
                  style: ReelVaultTypography.titleMd.copyWith(
                    color: tokens.error,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return PressableScale(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: ReelVaultTokens.gutterLg),
        decoration: BoxDecoration(
          color: tokens.surfaceContainerHigh.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(ReelVaultTokens.radiusLg),
          border: Border.all(
            color: tokens.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 24, color: iconColor ?? tokens.onSurface),
            const SizedBox(height: ReelVaultTokens.gutterSm),
            Text(
              label,
              style: ReelVaultTypography.labelMd.copyWith(
                color: tokens.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.icon,
    required this.title,
    required this.trailing,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: ReelVaultTokens.gutterLg,
          vertical: ReelVaultTokens.gutterMd,
        ),
        child: Row(
          children: [
            Icon(icon, size: 22, color: tokens.onSurface),
            const SizedBox(width: ReelVaultTokens.gutterMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: ReelVaultTypography.titleMd),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: ReelVaultTypography.labelSm.copyWith(
                        color: tokens.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}

class _OptionDivider extends StatelessWidget {
  const _OptionDivider({required this.tokens});

  final ReelVaultTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      color: tokens.outlineVariant.withValues(alpha: 0.4),
    );
  }
}
