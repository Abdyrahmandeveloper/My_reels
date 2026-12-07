import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:photo_manager/photo_manager.dart';

const List<String> _monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// A picture that either comes from the device gallery or from a bundled
/// asset (used by the desktop demo library).
@immutable
class MediaImage {
  const MediaImage.device(AssetEntity this.entity) : asset = null;

  const MediaImage.asset(String this.asset) : entity = null;

  final AssetEntity? entity;
  final String? asset;

  bool get isDevice => entity != null;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is MediaImage &&
            other.entity?.id == entity?.id &&
            other.asset == asset);
  }

  @override
  int get hashCode => Object.hash(entity?.id, asset);
}

@immutable
class GalleryVideo {
  const GalleryVideo({
    required this.id,
    required this.fileName,
    required this.folderIds,
    required this.folderName,
    required this.folderPath,
    required this.createdAt,
    required this.duration,
    required this.width,
    required this.height,
    required this.sizeBytes,
    this.entity,
    this.assetPath,
  });

  final String id;
  final String fileName;
  final List<String> folderIds;

  /// The album a clip is shown under (first matching album on the device).
  final String folderName;
  final String folderPath;
  final DateTime createdAt;
  final Duration duration;
  final int width;
  final int height;
  final int sizeBytes;

  /// Device asset. Null for the demo library.
  final AssetEntity? entity;

  /// Bundled thumbnail used by the demo library.
  final String? assetPath;

  bool get isPlayable => entity != null;

  MediaImage get thumbnail => entity != null
      ? MediaImage.device(entity!)
      : MediaImage.asset(assetPath ?? 'assets/images/post_bigsur.png');

  bool get isPortrait => height >= width;

  double get aspectRatio {
    if (width <= 0 || height <= 0) return 9 / 16;
    return width / height;
  }

  /// Aspect ratio used on feed cards: very tall and very wide clips are
  /// clamped so neither a 9:20 phone clip nor a 21:9 clip breaks the feed.
  double get feedAspectRatio => aspectRatio.clamp(0.75, 1.91);

  String get durationLabel => formatDuration(duration);

  String get dateLabel => formatDateLabel(createdAt);

  String get timeLabel => formatTimeLabel(createdAt);

  String get resolutionLabel {
    if (width <= 0 || height <= 0) return 'Unknown';
    final shortest = math.min(width, height);
    return shortest >= 2000 ? '$width × $height (4K)' : '$width × $height';
  }

  String get sizeLabel => formatBytes(sizeBytes);

  String get specsLabel => '$resolutionLabel · $sizeLabel';

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is GalleryVideo &&
            other.id == id &&
            other.fileName == fileName &&
            listEquals(other.folderIds, folderIds) &&
            other.folderName == folderName &&
            other.folderPath == folderPath &&
            other.createdAt == createdAt &&
            other.duration == duration &&
            other.width == width &&
            other.height == height &&
            other.sizeBytes == sizeBytes);
  }

  @override
  int get hashCode => Object.hash(
    id,
    fileName,
    Object.hashAll(folderIds),
    folderName,
    folderPath,
    createdAt,
    duration,
    width,
    height,
    sizeBytes,
  );
}

@immutable
class GalleryFolder {
  const GalleryFolder({
    required this.id,
    required this.name,
    required this.path,
    required this.videoCount,
    required this.totalBytes,
    required this.updatedAt,
    this.cover,
    this.isAll = false,
    this.isLiked = false,
  });

  final String id;
  final String name;
  final String path;
  final int videoCount;
  final int totalBytes;
  final DateTime updatedAt;
  final GalleryVideo? cover;
  final bool isAll;
  final bool isLiked;

  String get statsLabel =>
      '${formatClipCount(videoCount)} · ${formatBytes(totalBytes)}';

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is GalleryFolder &&
            other.id == id &&
            other.name == name &&
            other.path == path &&
            other.videoCount == videoCount &&
            other.totalBytes == totalBytes &&
            other.updatedAt == updatedAt &&
            other.cover == cover &&
            other.isAll == isAll &&
            other.isLiked == isLiked);
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    path,
    videoCount,
    totalBytes,
    updatedAt,
    cover,
    isAll,
    isLiked,
  );
}

@immutable
class GalleryLibrary {
  const GalleryLibrary({
    required this.folders,
    required this.videos,
    required this.scannedAt,
    this.isDemo = false,
  });

  final List<GalleryFolder> folders;

  /// Every video on the device, newest first.
  final List<GalleryVideo> videos;
  final DateTime scannedAt;
  final bool isDemo;

  int get totalBytes => videos.fold(0, (sum, video) => sum + video.sizeBytes);

  Duration get totalDuration =>
      videos.fold(Duration.zero, (sum, video) => sum + video.duration);

  GalleryFolder? folderById(String id) {
    for (final folder in folders) {
      if (folder.id == id) return folder;
    }
    return null;
  }

  GalleryVideo? videoById(String id) {
    for (final video in videos) {
      if (video.id == id) return video;
    }
    return null;
  }

  List<GalleryVideo> videosIn(
    String folderId, {
    Set<String>? likedIds,
    Set<String>? savedIds,
  }) {
    if (folderId == 'all') return videos;
    if (folderId == 'liked') {
      final liked = likedIds ?? const <String>{};
      return [
        for (final video in videos)
          if (liked.contains(video.id)) video,
      ];
    }
    if (folderId == 'saved') {
      final saved = savedIds ?? const <String>{};
      final liked = likedIds ?? const <String>{};
      return [
        for (final video in videos)
          if (saved.contains(video.id) || liked.contains(video.id)) video,
      ];
    }
    if (folderId == 'bookmarked') {
      final saved = savedIds ?? const <String>{};
      return [
        for (final video in videos)
          if (saved.contains(video.id)) video,
      ];
    }
    return [
      for (final video in videos)
        if (video.folderIds.contains(folderId)) video,
    ];
  }

  GalleryFolder? folderOfVideo(GalleryVideo video) {
    for (final folder in folders) {
      if (!folder.isAll &&
          !folder.isLiked &&
          folder.id == video.folderIds.firstOrNull) {
        return folder;
      }
    }
    return null;
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is GalleryLibrary &&
            other.scannedAt == scannedAt &&
            other.isDemo == isDemo &&
            listEquals(other.folders, folders) &&
            listEquals(other.videos, videos));
  }

  @override
  int get hashCode => Object.hash(
    scannedAt,
    isDemo,
    Object.hashAll(folders),
    Object.hashAll(videos),
  );
}

enum GalleryScanStage { permission, folders, videos, finalizing, done }

/// Stories show the newest clips of a folder: 3, 5 or 10 all fit here.
const int storyClipLimit = 10;

@immutable
class GalleryScanProgress {
  const GalleryScanProgress({
    required this.stage,
    required this.label,
    this.completed = 0,
    this.total = 0,
    this.folderCount = 0,
    this.discoveredFolders = const [],
  });

  static const GalleryScanProgress idle = GalleryScanProgress(
    stage: GalleryScanStage.permission,
    label: 'Checking gallery access',
  );

  final GalleryScanStage stage;
  final String label;
  final int completed;
  final int total;
  final int folderCount;
  final List<String> discoveredFolders;

  double get fraction {
    final stageWeight = switch (stage) {
      GalleryScanStage.permission => 0.08,
      GalleryScanStage.folders => 0.24,
      GalleryScanStage.videos => 0.84,
      GalleryScanStage.finalizing => 0.95,
      GalleryScanStage.done => 1.0,
    };
    if (stage != GalleryScanStage.videos || total <= 0) return stageWeight;
    final scanProgress = (completed / total).clamp(0.0, 1.0);
    return (0.32 + scanProgress * 0.52).clamp(0.0, 0.95);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is GalleryScanProgress &&
            other.stage == stage &&
            other.label == label &&
            other.completed == completed &&
            other.total == total &&
            other.folderCount == folderCount &&
            listEquals(other.discoveredFolders, discoveredFolders));
  }

  @override
  int get hashCode => Object.hash(
    stage,
    label,
    completed,
    total,
    folderCount,
    Object.hashAll(discoveredFolders),
  );
}

/// Fisher-Yates shuffle. Unlike `List.shuffle` with a fixed seed, the caller
/// supplies a fresh random seed each time so "Shuffle" really reshuffles.
List<T> trueShuffle<T>(List<T> input, {required int seed}) {
  final result = List<T>.of(input);
  final random = math.Random(seed);
  for (var i = result.length - 1; i > 0; i--) {
    final j = random.nextInt(i + 1);
    final tmp = result[i];
    result[i] = result[j];
    result[j] = tmp;
  }
  return result;
}

/// A seeded shuffle whose order survives a clip being removed.
///
/// Fisher-Yates over a shorter list is a completely different permutation, so
/// removing one clip used to reshuffle the whole Reels feed and drop the user
/// on a random video. Sorting by a per-clip hash of the seed keeps every other
/// clip exactly where it was: the clip after the removed one slides into its
/// slot and the clips above it stay above it.
List<T> stableSeededShuffle<T>(
  List<T> input, {
  required int seed,
  required String Function(T item) idOf,
}) {
  final keys = <String, int>{
    for (final item in input) idOf(item): _shuffleKey(idOf(item), seed),
  };
  final result = List<T>.of(input);
  result.sort((a, b) {
    final byKey = keys[idOf(a)]!.compareTo(keys[idOf(b)]!);
    if (byKey != 0) return byKey;
    return idOf(a).compareTo(idOf(b));
  });
  return result;
}

/// FNV-1a over `seed:videoId`, finished with an avalanche step so neighbouring
/// ids do not land next to each other in the feed.
int _shuffleKey(String id, int seed) {
  var hash = 0x811c9dc5;
  final text = '$seed\u0000$id';
  for (var i = 0; i < text.length; i++) {
    hash ^= text.codeUnitAt(i);
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  hash ^= hash >> 16;
  hash = (hash * 0x7feb352d) & 0xFFFFFFFF;
  hash ^= hash >> 15;
  hash = (hash * 0x846ca68b) & 0xFFFFFFFF;
  hash ^= hash >> 16;
  return hash;
}

List<GalleryVideo> sortGalleryVideos(
  Iterable<GalleryVideo> videos, {
  required bool newestFirst,
}) {
  final result = List<GalleryVideo>.of(videos);
  result.sort((a, b) {
    final byDate = newestFirst
        ? b.createdAt.compareTo(a.createdAt)
        : a.createdAt.compareTo(b.createdAt);
    if (byDate != 0) return byDate;
    return a.id.compareTo(b.id);
  });
  return result;
}

String formatDuration(Duration duration) {
  final totalSeconds = math.max(0, duration.inSeconds);
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final mm = minutes.toString().padLeft(2, '0');
  final ss = seconds.toString().padLeft(2, '0');
  if (hours > 0) return '$hours:$mm:$ss';
  return '$mm:$ss';
}

String formatClockLabel(Duration duration) {
  final seconds = math.max(0, duration.inSeconds);
  return '${(seconds ~/ 60).toString().padLeft(2, '0')}:'
      '${(seconds % 60).toString().padLeft(2, '0')}';
}

String formatBytes(int bytes) {
  if (bytes <= 0) return '0 MB';
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  final decimals = value >= 100 || unit <= 1 ? 0 : 1;
  return '${value.toStringAsFixed(decimals)} ${units[unit]}';
}

String formatClipCount(int count) =>
    '${formatCount(count)} ${count == 1 ? 'clip' : 'clips'}';

String formatCount(int value) {
  final text = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    if (i > 0 && (text.length - i) % 3 == 0) buffer.write(',');
    buffer.write(text[i]);
  }
  return buffer.toString();
}

String formatDateLabel(DateTime date) {
  return '${_monthNames[date.month - 1]} ${date.day}, ${date.year}';
}

String formatTimeLabel(DateTime date) {
  return '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}';
}

/// "Today", "Yesterday", "3 days ago" or a short date for older clips.
String relativeDateLabel(DateTime date, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  final today = DateTime(reference.year, reference.month, reference.day);
  final day = DateTime(date.year, date.month, date.day);
  final difference = today.difference(day).inDays;
  if (difference <= 0) return 'Today';
  if (difference == 1) return 'Yesterday';
  if (difference < 7) return '$difference days ago';
  return formatDateLabel(date);
}

String folderSlug(String value) {
  return value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '').trim();
}
