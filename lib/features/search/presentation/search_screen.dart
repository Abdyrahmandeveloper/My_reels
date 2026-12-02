import 'package:flutter/material.dart';
import 'package:my_reels/features/search/presentation/widgets/explore_video_grid.dart';
import 'package:my_reels/features/search/presentation/widgets/search_header_bar.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        SearchHeaderBar(),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.only(bottom: ReelVaultTokens.gutterSm),
            child: ExploreVideoGrid(),
          ),
        ),
      ],
    );
  }
}
