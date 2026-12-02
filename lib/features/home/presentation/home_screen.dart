import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/features/home/presentation/home_notifier.dart';
import 'package:my_reels/features/home/presentation/widgets/folder_stories_bar.dart';
import 'package:my_reels/features/home/presentation/widgets/home_top_bar.dart';
import 'package:my_reels/features/home/presentation/widgets/reel_post_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postCount =
        ref.watch(homeNotifierProvider.select((s) => s.posts.length));

    return Column(
      children: [
        const HomeTopBar(),
        Expanded(
          child: CustomScrollView(
            slivers: [
              const SliverToBoxAdapter(
                child: FolderStoriesBar(),
              ),
              SliverList.builder(
                itemCount: postCount,
                itemBuilder: (context, index) => ReelPostCard(index: index),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
