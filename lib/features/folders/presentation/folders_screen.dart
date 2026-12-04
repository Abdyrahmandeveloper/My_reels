import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/features/folders/presentation/folders_notifier.dart';
import 'package:my_reels/features/folders/presentation/widgets/folder_profile_view.dart';
import 'package:my_reels/features/folders/presentation/widgets/folders_album_grid.dart';
import 'package:my_reels/features/folders/presentation/widgets/folders_header_bar.dart';

class FoldersScreen extends ConsumerWidget {
  const FoldersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedFolderId = ref.watch(
      foldersNotifierProvider.select((state) => state.selectedFolderId),
    );
    final folders = ref.watch(
      foldersNotifierProvider.select((state) => state.folders),
    );

    final selectedFolder = selectedFolderId == null
        ? null
        : folders.where((folder) => folder.id == selectedFolderId).firstOrNull;

    if (selectedFolder != null) {
      return FolderProfileView(folder: selectedFolder);
    }

    return const Column(
      children: [
        FoldersHeaderBar(),
        Expanded(child: FoldersAlbumGrid()),
      ],
    );
  }
}
