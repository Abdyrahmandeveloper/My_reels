import 'package:flutter/foundation.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';

@immutable
class StoryClip {
  const StoryClip({
    required this.id,
    required this.fileName,
    required this.image,
    required this.durationLabel,
    required this.capturedAt,
    required this.playDuration,
    this.video,
  });

  final String id;
  final String fileName;
  final MediaImage image;
  final String durationLabel;
  final String capturedAt;
  final Duration playDuration;
  final GalleryVideo? video;

  String get metaLabel => '$durationLabel · $capturedAt';
}

@immutable
class StorySet {
  const StorySet({
    required this.folderId,
    required this.title,
    required this.avatar,
    required this.clips,
  });

  final String folderId;
  final String title;
  final MediaImage avatar;
  final List<StoryClip> clips;

  StorySet copyWith({List<StoryClip>? clips}) {
    return StorySet(
      folderId: folderId,
      title: title,
      avatar: avatar,
      clips: clips ?? this.clips,
    );
  }
}
