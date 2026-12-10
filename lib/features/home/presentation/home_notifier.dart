import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/features/folders/presentation/folder_cover_notifier.dart';
import 'package:my_reels/features/home/domain/home_models.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/interactions_notifier.dart';
import 'package:my_reels/features/library/presentation/library_notifier.dart';
import 'package:my_reels/features/library/presentation/library_prefs_notifier.dart';
import 'package:my_reels/features/reels_feed/domain/reels_feed_models.dart';
import 'package:my_reels/features/reels_feed/presentation/reels_feed_notifier.dart';

final class HomeNotifier extends Notifier<HomeState> {
  int _seedCounter = 0;

  @override
  HomeState build() {
    return HomeState(shuffleSeed: _nextSeed());
  }

  int _nextSeed() {
    _seedCounter++;
    return DateTime.now().microsecondsSinceEpoch ~/ 11 +
        _seedCounter * 6151 +
        math.Random().nextInt(1 << 20);
  }

  void setSortMode(HomeSortMode mode) {
    if (mode == HomeSortMode.shuffle) {
      state = state.copyWith(sortMode: mode, shuffleSeed: _nextSeed());
      return;
    }
    if (state.sortMode == mode) return;
    state = state.copyWith(sortMode: mode);
  }

  void setLikedOnly(bool value) {
    if (state.likedOnly == value) return;
    state = state.copyWith(likedOnly: value);
  }

  void setHideSaved(bool value) {
    if (state.hideSaved == value) return;
    state = state.copyWith(hideSaved: value);
  }

  void selectStory(String storyId) {
    if (state.selectedStoryId == storyId) return;
    state = state.copyWith(selectedStoryId: storyId);
  }
}

final homeNotifierProvider = NotifierProvider<HomeNotifier, HomeState>(
  HomeNotifier.new,
);

/// Home cards use the same real clips as Reels, ordered by the feed settings.
final homeClipsProvider = Provider<List<ReelClipItem>>((ref) {
  final library = ref.watch(libraryProvider.select((s) => s.library));
  if (library == null) return const [];
  final home = ref.watch(homeNotifierProvider);
  final interactions = ref.watch(interactionsProvider);
  final prefs = ref.watch(libraryPrefsProvider);

  final videos = [
    for (final video in library.videos)
      if (!interactions.isHidden(video.id) &&
          video.folderIds.any(prefs.isVisible) &&
          video.folderIds.any(prefs.isInFeed) &&
          (!home.likedOnly || interactions.isLiked(video.id)) &&
          (!home.hideSaved || !interactions.isSaved(video.id)))
        video,
  ];

  final ordered = switch (home.sortMode) {
    HomeSortMode.newest => sortGalleryVideos(videos, newestFirst: true),
    HomeSortMode.oldest => sortGalleryVideos(videos, newestFirst: false),
    HomeSortMode.shuffle => trueShuffle(videos, seed: home.shuffleSeed),
  };

  final covers = resolvedFolderCovers(library, ref.watch(folderCoverProvider));

  return List<ReelClipItem>.unmodifiable([
    for (final video in ordered)
      buildReelClip(video, library, interactions, covers: covers),
  ]);
});

/// Story ring: the whole library plus one ring per real device album.
/// Each ring only holds the folder's latest [storyClipLimit] clips.
final homeStoriesProvider = Provider<List<FolderStory>>((ref) {
  final library = ref.watch(libraryProvider.select((s) => s.library));
  if (library == null) return const [];
  final prefs = ref.watch(libraryPrefsProvider);
  final hidden = prefs.hiddenFolderIds;
  final interactions = ref.watch(interactionsProvider);
  final pickedCovers = ref.watch(folderCoverProvider);

  final stories = <FolderStory>[];
  final allVisible = library.videos
      .where(
        (video) =>
            !interactions.isHidden(video.id) &&
            video.folderIds.any(
              (id) => !hidden.contains(id) && prefs.isInFeed(id),
            ),
      )
      .length;
  if (allVisible > 0) {
    stories.add(
      FolderStory(
        id: 'all',
        label: 'All Videos',
        ringTone: StoryRingTone.accent,
        usesLibraryIcon: true,
        clipCount: allVisible.clamp(0, storyClipLimit),
      ),
    );
  }

  var index = 0;
  for (final folder in library.folders) {
    if (folder.isAll || folder.isLiked) continue;
    if (hidden.contains(folder.id)) continue;
    if (!prefs.isInFeed(folder.id)) continue;
    final folderVideos = library
        .videosIn(folder.id, likedIds: interactions.likedIds)
        .where((video) => !interactions.isHidden(video.id))
        .toList();
    if (folderVideos.isEmpty) continue;
    final pickedId = pickedCovers.videoIdFor(folder.id);
    GalleryVideo? picked;
    if (pickedId != null) {
      for (final video in folderVideos) {
        if (video.id == pickedId) {
          picked = video;
          break;
        }
      }
    }
    stories.add(
      FolderStory(
        id: folder.id,
        label: folder.name,
        ringTone: index.isEven ? StoryRingTone.primary : StoryRingTone.subtle,
        cover:
            pickedCovers.imageFor(folder.id) ??
            picked?.thumbnail ??
            folderVideos.first.thumbnail,
        clipCount: folderVideos.length.clamp(0, storyClipLimit),
      ),
    );
    index++;
  }
  return List.unmodifiable(stories);
});
