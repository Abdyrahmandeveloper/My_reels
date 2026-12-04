import 'package:flutter/material.dart';
import 'package:my_reels/features/saved_clips/presentation/widgets/saved_clips_grid.dart';
import 'package:my_reels/features/saved_clips/presentation/widgets/saved_header_bar.dart';

class SavedClipsScreen extends StatelessWidget {
  const SavedClipsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        SavedHeaderBar(),
        Expanded(child: SavedClipsGrid()),
      ],
    );
  }
}
