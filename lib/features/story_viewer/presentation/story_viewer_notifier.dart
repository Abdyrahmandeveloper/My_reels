import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/features/folders/presentation/folder_cover_notifier.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/interactions_notifier.dart';
import 'package:my_reels/features/library/presentation/library_notifier.dart';
import 'package:my_reels/features/library/presentation/library_prefs_notifier.dart';
import 'package:my_reels/features/story_viewer/domain/story_viewer_models.dart';

final class StoryViewerState {
  const StoryViewerState({
    this.sets = const [],
    this.setIndex = 0,
    this.clipIndex = 0,
    this.isPaused = false,
    this.isMuted = false,
  });

  final List<StorySet> sets;
  final int setIndex;
  final int clipIndex;
  final bool isPaused;
  final bool isMuted;

  StorySet? get currentSet =>
      sets.isEmpty ? null : sets[math.min(setIndex, sets.length - 1)];

  StoryClip? get currentClip {
    final set = currentSet;
    if (set == null || set.clips.isEmpty) return null;
    return set.clips[math.min(clipIndex, set.clips.length - 1)];
  }

  StoryViewerState copyWith({
    List<StorySet>? sets,
    int? setIndex,
    int? clipIndex,
    bool? isPaused,
    bool? isMuted,
  }) {
    return StoryViewerState(
      sets: sets ?? this.sets,
      setIndex: setIndex ?? this.setIndex,
      clipIndex: clipIndex ?? this.clipIndex,
      isPaused: isPaused ?? this.isPaused,
      isMuted: isMuted ?? this.isMuted,
    );
  }
}

final class StoryViewerNotifier extends Notifier<StoryViewerState> {
  @override
  StoryViewerState build() => const StoryViewerState();

  void openFolder(String folderId) {
    final library = ref.read(libraryProvider).library;
    if (library == null || library.videos.isEmpty) return;
    final interactions = ref.read(interactionsProvider);
    final hiddenFolders = ref.read(libraryPrefsProvider).hiddenFolderIds;
    final pickedCovers = ref.read(folderCoverProvider);

    StorySet? buildSet({
      required String id,
      required String title,
      required MediaImage avatar,
      required List<GalleryVideo> videos,
    }) {
      final latest = sortGalleryVideos(videos, newestFirst: true)
          .where((video) => !interactions.isHidden(video.id))
          .take(storyClipLimit)
          .toList();
      if (latest.isEmpty) return null;
      return StorySet(
        folderId: id,
        title: title,
        avatar: avatar,
        clips: [
          for (final video in latest)
            StoryClip(
              id: video.id,
              fileName: video.fileName,
              image: video.thumbnail,
              durationLabel: video.durationLabel,
              capturedAt: video.dateLabel,
              playDuration: _playDuration(video),
              video: video,
            ),
        ],
      );
    }

    final visible = [
      for (final video in library.videos)
        if (video.folderIds.any((id) => !hiddenFolders.contains(id))) video,
    ];

    final sets = <StorySet>[];
    final allSet = buildSet(
      id: 'all',
      title: 'All Videos',
      avatar: visible.firstOrNull?.thumbnail ?? library.videos.first.thumbnail,
      videos: visible,
    );
    if (allSet != null) sets.add(allSet);

    final likedVideos = [
      for (final video in visible)
        if (interactions.isLiked(video.id)) video,
    ];
    if (likedVideos.isNotEmpty) {
      final likedSet = buildSet(
        id: 'liked',
        title: 'Liked Clips',
        avatar: likedVideos.first.thumbnail,
        videos: likedVideos,
      );
      if (likedSet != null) sets.add(likedSet);
    }

    for (final folder in library.folders) {
      if (folder.isAll || folder.isLiked) continue;
      if (hiddenFolders.contains(folder.id)) continue;
      final folderVideos = library.videosIn(
        folder.id,
        likedIds: interactions.likedIds,
      );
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
      final set = buildSet(
        id: folder.id,
        title: folder.name,
        avatar:
            pickedCovers.imageFor(folder.id) ??
            picked?.thumbnail ??
            folder.cover?.thumbnail ??
            (folderVideos.firstOrNull?.thumbnail ??
                library.videos.first.thumbnail),
        videos: folderVideos,
      );
      if (set != null) sets.add(set);
    }

    if (sets.isEmpty) {
      state = const StoryViewerState(isPaused: false);
      return;
    }

    var index = sets.indexWhere((set) => set.folderId == folderId);
    if (index < 0) index = 0;
    state = StoryViewerState(
      sets: sets,
      setIndex: index,
      clipIndex: 0,
      isPaused: false,
      isMuted: state.isMuted,
    );
  }

  Duration _playDuration(GalleryVideo video) {
    final millis = video.duration.inMilliseconds;
    if (millis <= 0) return const Duration(seconds: 5);
    return Duration(milliseconds: millis.clamp(3000, 15000));
  }

  /// Returns true when there is no further story to show.
  bool nextClip() {
    final current = state.currentSet;
    if (current == null) return true;

    if (state.clipIndex + 1 < current.clips.length) {
      state = state.copyWith(clipIndex: state.clipIndex + 1, isPaused: false);
      return false;
    }

    if (state.setIndex + 1 < state.sets.length) {
      state = state.copyWith(
        setIndex: state.setIndex + 1,
        clipIndex: 0,
        isPaused: false,
      );
      return false;
    }

    return true;
  }

  /// Jumps straight to the first clip of the next folder, skipping the rest of
  /// this folder without watching it. Returns false at the last folder.
  bool nextSet() {
    if (state.setIndex + 1 >= state.sets.length) return false;
    state = state.copyWith(
      setIndex: state.setIndex + 1,
      clipIndex: 0,
      isPaused: false,
    );
    return true;
  }

  /// Jumps straight to the first clip of the previous folder. Returns false at
  /// the first folder so the swipe does nothing instead of closing.
  bool previousSet() {
    if (state.setIndex <= 0) return false;
    state = state.copyWith(
      setIndex: state.setIndex - 1,
      clipIndex: 0,
      isPaused: false,
    );
    return true;
  }

  /// Returns false when the current clip was restarted because there is no
  /// previous story before it.
  bool previousClip() {
    if (state.clipIndex > 0) {
      state = state.copyWith(clipIndex: state.clipIndex - 1, isPaused: false);
      return true;
    }

    if (state.setIndex > 0) {
      final previousSet = state.sets[state.setIndex - 1];
      state = state.copyWith(
        setIndex: state.setIndex - 1,
        clipIndex: math.max(0, previousSet.clips.length - 1),
        isPaused: false,
      );
      return true;
    }

    state = state.copyWith(isPaused: false);
    return false;
  }

  /// Returns true when the viewer has no stories left to display.
  bool deleteCurrentClip() {
    final set = state.currentSet;
    final clip = state.currentClip;
    if (set == null || clip == null) return true;

    final remainingClips = [...set.clips]
      ..removeWhere((item) => item.id == clip.id);
    final sets = [...state.sets];

    if (remainingClips.isEmpty) {
      sets.removeAt(state.setIndex);
      if (sets.isEmpty) {
        state = const StoryViewerState();
        return true;
      }
      state = state.copyWith(
        sets: sets,
        setIndex: math.min(state.setIndex, sets.length - 1),
        clipIndex: 0,
        isPaused: false,
      );
      return false;
    }

    sets[state.setIndex] = set.copyWith(clips: remainingClips);
    state = state.copyWith(
      sets: sets,
      clipIndex: math.min(state.clipIndex, remainingClips.length - 1),
      isPaused: false,
    );
    return false;
  }

  void setPaused(bool paused) {
    if (state.isPaused == paused) return;
    state = state.copyWith(isPaused: paused);
  }

  void toggleMute() {
    state = state.copyWith(isMuted: !state.isMuted);
  }
}

final storyViewerProvider =
    NotifierProvider<StoryViewerNotifier, StoryViewerState>(
      StoryViewerNotifier.new,
    );
