import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/core/navigation/app_nav.dart';
import 'package:my_reels/core/widgets/my_reels_sheet.dart';
import 'package:my_reels/core/widgets/pressable_scale.dart';
import 'package:my_reels/features/folders/domain/folders_models.dart';
import 'package:my_reels/features/folders/presentation/folders_notifier.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:my_reels/features/reels_feed/presentation/open_video_as_reel.dart';
import 'package:my_reels/features/reels_feed/presentation/reels_feed_notifier.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

Future<void> showHomeLibrarySheet(
  BuildContext context,
  WidgetRef ref, {
  bool forReels = false,
}) {
  return showMyReelsSheet<void>(
    context,
    builder: (sheetContext) => Consumer(
      builder: (context, sheetRef, _) {
        final folders = sheetRef.watch(
          foldersNotifierProvider.select((s) => s.folders),
        );
        final selectedFolderId = sheetRef.watch(
          foldersNotifierProvider.select((s) => s.selectedFolderId),
        );
        final reelsFolderId = sheetRef.watch(
          reelsFeedNotifierProvider.select((s) => s.folderId),
        );
        final activeFolderId = forReels
            ? (reelsFolderId ?? 'all')
            : (selectedFolderId ?? (folders.isEmpty ? null : folders.first.id));

        return MyReelsSheet(
          children: [
            const MyReelsSheetGrabber(),
            MyReelsSheetHeader(
              title: 'My Reels',
              subtitle: 'Switch library or open a folder profile',
              onClose: () => Navigator.of(sheetContext).maybePop(),
            ),
            for (final folder in folders)
              _LibraryFolderRow(
                folder: folder,
                selected: folder.id == activeFolderId,
                onTap: () {
                  Navigator.of(sheetContext).maybePop();
                  if (forReels) {
                    if (folder.id == 'all') {
                      sheetRef
                          .read(reelsFeedNotifierProvider.notifier)
                          .showAllVideos();
                    } else {
                      playFolderAsReels(sheetRef, folder.id);
                    }
                    return;
                  }
                  sheetRef
                      .read(foldersNotifierProvider.notifier)
                      .openFolder(folder.id);
                  sheetRef
                      .read(appNavTabProvider.notifier)
                      .selectTab(AppNavTab.folders);
                },
              ),
          ],
        );
      },
    ),
  );
}

class _LibraryFolderRow extends StatelessWidget {
  const _LibraryFolderRow({
    required this.folder,
    required this.selected,
    required this.onTap,
  });

  final FolderAlbum folder;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return PressableScale(
      onTap: onTap,
      semanticLabel: 'Open ${folder.name} folder',
      child: Container(
        padding: const EdgeInsets.all(ReelVaultTokens.gutterSm),
        decoration: BoxDecoration(
          color: selected
              ? tokens.accent.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(ReelVaultTokens.radiusLg),
          border: Border.all(
            color: selected
                ? tokens.accent.withValues(alpha: 0.55)
                : tokens.outlineVariant.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(ReelVaultTokens.radiusMd),
              child: MediaThumbnail(
                image: folder.cover,
                width: 40,
                height: 40,
                decodeSize: 120,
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
                    folder.statsLabel,
                    style: ReelVaultTypography.monoSm.copyWith(
                      color: tokens.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: ReelVaultTokens.gutterSm),
            Icon(
              selected
                  ? MaterialSymbols.checkCircleFilled
                  : MaterialSymbols.chevronRight,
              size: 20,
              color: selected ? tokens.accent : tokens.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
