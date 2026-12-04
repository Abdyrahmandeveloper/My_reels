import 'package:flutter/foundation.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/reels_feed/domain/reels_feed_models.dart';

@immutable
class VideoFileInfo {
  const VideoFileInfo({
    required this.id,
    required this.fileName,
    required this.folderName,
    required this.folderPath,
    required this.thumbnail,
    required this.dateLabel,
    required this.durationLabel,
    required this.devicePath,
    this.timeLabel = '--:--',
    this.sizeLabel = '—',
    this.resolution = '—',
    this.frameRate = '—',
    this.codec = '—',
    this.tags = const [],
    this.isSaved = false,
  });

  final String id;
  final String fileName;
  final String folderName;
  final String folderPath;
  final MediaImage thumbnail;
  final String dateLabel;
  final String timeLabel;
  final String durationLabel;
  final String sizeLabel;
  final String resolution;
  final String frameRate;
  final String codec;
  final String devicePath;
  final List<String> tags;
  final bool isSaved;

  String get extension {
    final dot = fileName.lastIndexOf('.');
    return dot < 0 ? '.mp4' : fileName.substring(dot);
  }

  String get nameWithoutExtension {
    final dot = fileName.lastIndexOf('.');
    return dot < 0 ? fileName : fileName.substring(0, dot);
  }

  String get metaLabel => '$durationLabel · $dateLabel · $timeLabel';

  factory VideoFileInfo.fromReelClip(ReelClipItem clip) {
    final video = clip.video;
    final path = video.folderPath.trim();
    return VideoFileInfo(
      id: clip.id,
      fileName: clip.fileName,
      folderName: clip.folderName,
      folderPath: clip.folderPath,
      thumbnail: video.thumbnail,
      dateLabel: clip.dateLabel,
      timeLabel: clip.timeLabel,
      durationLabel: video.durationLabel,
      sizeLabel: video.sizeLabel,
      resolution: video.resolutionLabel,
      frameRate: video.isPortrait ? 'Portrait' : 'Landscape',
      codec: 'Device video',
      devicePath: path.isEmpty ? clip.fileName : '$path/${clip.fileName}',
      tags: clip.hashtags,
      isSaved: clip.isSaved,
    );
  }
}

@immutable
class MoveFolderOption {
  const MoveFolderOption({
    required this.id,
    required this.name,
    required this.clipsLabel,
    required this.path,
  });

  final String id;
  final String name;
  final String clipsLabel;
  final String path;
}
