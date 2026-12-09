import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/features/folders/presentation/folder_cover_notifier.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/interactions_notifier.dart';
import 'package:my_reels/features/library/presentation/library_notifier.dart';
import 'package:my_reels/features/library/presentation/library_prefs_notifier.dart';
import 'package:my_reels/features/library/presentation/watch_history_notifier.dart';
import 'package:my_reels/features/reels_feed/domain/reels_feed_models.dart';
import 'package:my_reels/features/smart_collections/domain/smart_collection.dart';

final class ReelsFeedNotifier extends Notifier<ReelsFeedState> {
  int _seedCounter = 0;

  /// The last clip the user was on, per feed scope (album, collection, sort
  /// mode and shuffle seed). Reopening the same scope resumes there instead of
  /// jumping back to the first clip. This is what keeps a hand-off clip from
  /// throwing the whole feed back to the start.
  final Map<String, String> _lastClipByScope = <String, String>{};

  /// Identifies the ordered feed a position belongs to. The focused clip is
  /// left out on purpose: opening a clip from Search must not create a new
  /// scope, so the feed the user was on can still be found again.
  static String scopeKeyOf(ReelsFeedState state) =>
      '${state.folderId ?? 'all'}|${state.collection?.name ?? '-'}|'
      '${state.sortMode}|${state.shuffleSeed}';

  /// Remembers the clip the user is looking at in the current scope.
  void rememberClip(String clipId) {
    final key = scopeKeyOf(state);
    if (_lastClipByScope[key] == clipId) return;
    _lastClipByScope[key] = clipId;
  }

  /// The clip to show when [state]'s scope is opened again, if it still exists.
  String? resumeClipId(ReelsFeedState state) =>
      _lastClipByScope[scopeKeyOf(state)];

  @override
  ReelsFeedState build() {
    return ReelsFeedState(shuffleSeed: _nextSeed());
  }

  int _nextSeed() {
    _seedCounter++;
    return (DateTime.now().microsecondsSinceEpoch ~/ 7) +
        _seedCounter * 7919 +
        math.Random().nextInt(1 << 20);
  }

  /// Regenerates the order every time Shuffle is picked, so it is a real
  /// reshuffle instead of the same "random" sequence.
  void selectSortMode(ReelsSortMode mode) {
    if (mode == ReelsSortMode.shuffle) {
      state = state.copyWith(sortMode: mode, shuffleSeed: _nextSeed());
      return;
    }
    if (state.sortMode == mode) return;
    state = state.copyWith(sortMode: mode);
  }

  void reshuffle() {
    state = state.copyWith(
      sortMode: ReelsSortMode.shuffle,
      shuffleSeed: _nextSeed(),
    );
  }

  void openFolder(String folderId, {bool shuffle = false}) {
    state = state.copyWith(
      folderId: folderId,
      sortMode: shuffle ? ReelsSortMode.shuffle : state.sortMode,
      shuffleSeed: shuffle ? _nextSeed() : null,
      focusedClipId: null,
      collection: null,
      collectionIds: null,
    );
  }

  void showAllVideos({bool shuffle = false}) {
    if (!shuffle &&
        state.folderId == null &&
        state.collection == null &&
        state.focusedClipId == null) {
      return;
    }
    state = state.copyWith(
      folderId: null,
      sortMode: shuffle ? ReelsSortMode.shuffle : state.sortMode,
      shuffleSeed: shuffle ? _nextSeed() : null,
      focusedClipId: null,
      collection: null,
      collectionIds: null,
    );
  }

  /// Plays a ready-made slice such as long clips or this week's recordings.
  ///
  /// The matching clips are captured once, when the segment is opened. If the
  /// filter were re-evaluated while the feed plays, every clip would leave
  /// "Never watched" (and the count would drop) the moment it starts, which
  /// made the reel jump to a new video on its own until nothing was left.
  void openCollection(SmartCollection collection) {
    state = state.copyWith(
      collection: collection,
      collectionIds: _collectionClipIds(collection),
      folderId: null,
      focusedClipId: null,
    );
  }

  List<String> _collectionClipIds(SmartCollection collection) {
    final library = ref.read(libraryProvider).library;
    if (library == null) return const [];
    final interactions = ref.read(interactionsProvider);
    final prefs = ref.read(libraryPrefsProvider);
    final history = ref.read(watchHistoryProvider);
    return [
      for (final video in library.videos)
        if (!interactions.isHidden(video.id) &&
            video.folderIds.any(prefs.isVisible) &&
            collection.matches(video, lastWatched: history.lastWatched))
          video.id,
    ];
  }

  /// Opens [clipId] and scrolls the feed to it. Keeps the current album scope
  /// unless [folderId] is provided.
  void focusClip(String clipId, {String? folderId}) {
    state = state.copyWith(
      focusedClipId: clipId,
      folderId: folderId ?? state.folderId,
      collection: null,
      collectionIds: null,
    );
  }
}

final reelsFeedNotifierProvider =
    NotifierProvider<ReelsFeedNotifier, ReelsFeedState>(ReelsFeedNotifier.new);

/// The actual playable feed: device videos filtered by the selected album,
/// ordered by the selected mode and merged with this session's likes/saves.
final reelsClipsProvider = Provider<List<ReelClipItem>>((ref) {
  final library = ref.watch(libraryProvider.select((s) => s.library));
  if (library == null) return const [];

  final feed = ref.watch(reelsFeedNotifierProvider);
  final interactions = ref.watch(interactionsProvider);
  final prefs = ref.watch(libraryPrefsProvider);
  final history = ref.watch(watchHistoryProvider);
  final covers = resolvedFolderCovers(
    library,
    ref.watch(folderCoverProvider).coverByFolder,
  );

  final scope = feed.folderId ?? 'all';
  final collection = feed.collection;
  final snapshot = feed.collectionIds;
  final capturedIds = snapshot?.toSet();
  bool inCollection(GalleryVideo video) {
    if (collection == null) return true;
    if (capturedIds != null) return capturedIds.contains(video.id);
    // No snapshot (a state built without one): fall back to the live filter.
    return collection.matches(video, lastWatched: history.lastWatched);
  }

  final source = [
    for (final video in library.videosIn(
      scope,
      likedIds: interactions.likedIds,
      savedIds: interactions.savedIds,
    ))
      if (!interactions.isHidden(video.id) &&
          video.folderIds.any(prefs.isVisible) &&
          video.folderIds.any(prefs.isInFeed) &&
          inCollection(video))
        video,
  ];

  final ordered = switch (feed.sortMode) {
    ReelsSortMode.newest => sortGalleryVideos(source, newestFirst: true),
    ReelsSortMode.oldest => sortGalleryVideos(source, newestFirst: false),
    // A keyed shuffle instead of Fisher-Yates: removing one clip must not
    // reorder the clips the user has not deleted.
    ReelsSortMode.shuffle => stableSeededShuffle(
      source,
      seed: feed.shuffleSeed,
      idOf: (video) => video.id,
    ),
  };

  // A clip opened from Home, Search, Saved or Activity becomes the first clip
  // of the feed instead of a page somewhere in the middle with unrelated
  // clips above and below it. Swiping down continues with the same order and
  // swiping up stops at the top, so the feed never feels shuffled around the
  // clip the user picked.
  final focused = feed.focusedClipId;
  final anchored = focused == null ? ordered : _rotateTo(ordered, focused);

  return List<ReelClipItem>.unmodifiable([
    for (final video in anchored)
      buildReelClip(
        video,
        library,
        interactions,
        scope: scope,
        covers: covers,
      ),
  ]);
});

/// Moves [clipId] to the front while keeping the rest of the order intact.
List<GalleryVideo> _rotateTo(List<GalleryVideo> videos, String clipId) {
  final index = videos.indexWhere((video) => video.id == clipId);
  if (index <= 0) return videos;
  return [...videos.sublist(index), ...videos.sublist(0, index)];
}

ReelClipItem buildReelClip(
  GalleryVideo video,
  GalleryLibrary library,
  InteractionsState interactions, {
  String? scope,
  Map<String, MediaImage> covers = const {},
}) {
  final folderId =
      scope == null ||
          scope == 'all' ||
          scope == 'liked' ||
          scope == 'saved' ||
          scope == 'bookmarked'
      ? video.folderIds.firstOrNull ?? 'all'
      : scope;
  final folder = library.folderById(folderId);
  final avatar = covers[folderId] ?? folder?.cover?.thumbnail ?? video.thumbnail;

  return ReelClipItem(
    video: video,
    folderId: folderId,
    folderName: folder?.name ?? video.folderName,
    folderPath: folder?.path ?? video.folderPath,
    folderAvatar: avatar,
    fileName: interactions.displayName(video.id, video.fileName),
    hashtags: interactions.tagsFor(video.id),
    isLiked: interactions.isLiked(video.id),
    isSaved: interactions.isSaved(video.id),
    isMuted: interactions.isMuted(video.id),
  );
}

final reelsScopeTitleProvider = Provider<String>((ref) {
  final collection = ref.watch(
    reelsFeedNotifierProvider.select((state) => state.collection),
  );
  if (collection != null) return collection.label;
  final folderId = ref.watch(
    reelsFeedNotifierProvider.select((state) => state.folderId),
  );
  final folders = ref.watch(galleryFoldersProvider);
  if (folderId == null) return 'All Videos';
  if (folderId == 'liked') return 'Liked Clips';
  if (folderId == 'saved') return 'Saved Clips';
  if (folderId == 'bookmarked') return 'Bookmarked Clips';
  for (final folder in folders) {
    if (folder.id == folderId) return folder.name;
  }
  return 'All Videos';
});

final reelsScopeCountProvider = Provider<int>((ref) {
  return ref.watch(reelsClipsProvider).length;
});
