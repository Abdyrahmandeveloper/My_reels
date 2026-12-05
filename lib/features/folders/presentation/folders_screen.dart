import 'package:flutter/material.dart';
import 'package:my_reels/features/folders/presentation/widgets/folders_album_grid.dart';
import 'package:my_reels/features/folders/presentation/widgets/folders_header_bar.dart';
import 'package:my_reels/features/smart_collections/presentation/widgets/smart_collections_bar.dart';

class FoldersScreen extends StatelessWidget {
  const FoldersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        FoldersHeaderBar(),
        SmartCollectionsBar(),
        Expanded(child: FoldersAlbumGrid()),
      ],
    );
  }
}
