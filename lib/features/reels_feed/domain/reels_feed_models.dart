import 'package:flutter/foundation.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/smart_collections/domain/smart_collection.dart';

enum ReelsSortMode {
  shuffle('Shuffle'),
  newest('Newest First'),
  oldest('Oldest First');

  const ReelsSortMode(this.label);
  final String label;
}

@immutable
class ReelClipItem {
  const ReelClipItem({
    required this.video,
    required this.folderId,
    required this.folderName,
    required this.folderPath,
    required this.folderAvatar,
    required this.fileName,
    required this.hashtags,
    required this.isLiked,
    required this.isSaved,
    required this.isMuted,
  });

  final GalleryVideo video;
  final String folderId;
  final String folderName;
  final String folderPath;
  final MediaImage folderAvatar;
  final String fileName;
  final List<String> hashtags;
  final bool isLiked;
  final bool isSaved;
  final bool isMuted;

  String get id => video.id;

  MediaImage get frame => video.thumbnail;

  int get totalSeconds => video.duration.inSeconds;

  String get dateLabel => video.dateLabel;

  String get titleWithDate => '$fileName · ${video.dateLabel}';

  String get specsLabel => video.specsLabel;

  String get resolutionLabel => video.resolutionLabel;

  String get sizeLabel => video.sizeLabel;

  String get timeLabel => video.timeLabel;

  double get aspectRatio => video.aspectRatio;

  bool get isPortrait => video.isPortrait;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is ReelClipItem &&
            other.video == video &&
            other.folderId == folderId &&
            other.folderName == folderName &&
            other.folderPath == folderPath &&
            other.folderAvatar == folderAvatar &&
            other.fileName == fileName &&
            listEquals(other.hashtags, hashtags) &&
            other.isLiked == isLiked &&
            other.isSaved == isSaved &&
            other.isMuted == isMuted);
  }

  @override
  int get hashCode => Object.hash(
    video,
    folderId,
    folderName,
    folderPath,
    folderAvatar,
    fileName,
    Object.hashAll(hashtags),
    isLiked,
    isSaved,
    isMuted,
  );
}

@immutable
class ReelsFeedState {
  const ReelsFeedState({
    this.sortMode = ReelsSortMode.newest,
    this.folderId,
    this.shuffleSeed = 1,
    this.focusedClipId,
    this.collection,
    this.collectionIds,
  });

  final ReelsSortMode sortMode;

  /// Album currently played. Null means the whole device library.
  final String? folderId;
  final int shuffleSeed;

  /// Ready-made slice of the library (long clips, portrait, this week…).
  final SmartCollection? collection;

  /// The clips that were part of [collection] when it was opened. Keeping this
  /// snapshot is what stops the segment from changing under the user: watching
  /// a clip no longer removes it from the feed in the middle of a swipe (which
  /// used to auto-advance forever and count the clips down by one each time).
  final List<String>? collectionIds;

  /// Set when a clip is opened from outside Reels; the feed scrolls to it.
  final String? focusedClipId;

  ReelsFeedState copyWith({
    ReelsSortMode? sortMode,
    Object? folderId = _unset,
    int? shuffleSeed,
    Object? focusedClipId = _unset,
    Object? collection = _unset,
    Object? collectionIds = _unset,
  }) {
    return ReelsFeedState(
      sortMode: sortMode ?? this.sortMode,
      folderId: identical(folderId, _unset)
          ? this.folderId
          : folderId as String?,
      shuffleSeed: shuffleSeed ?? this.shuffleSeed,
      focusedClipId: identical(focusedClipId, _unset)
          ? this.focusedClipId
          : focusedClipId as String?,
      collection: identical(collection, _unset)
          ? this.collection
          : collection as SmartCollection?,
      collectionIds: identical(collectionIds, _unset)
          ? this.collectionIds
          : collectionIds as List<String>?,
    );
  }

  static const Object _unset = Object();

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is ReelsFeedState &&
            other.sortMode == sortMode &&
            other.folderId == folderId &&
            other.shuffleSeed == shuffleSeed &&
            other.focusedClipId == focusedClipId &&
            other.collection == collection &&
            listEquals(other.collectionIds, collectionIds));
  }

  @override
  int get hashCode => Object.hash(
    sortMode,
    folderId,
    shuffleSeed,
    focusedClipId,
    collection,
    collectionIds == null ? null : Object.hashAll(collectionIds!),
  );
}
