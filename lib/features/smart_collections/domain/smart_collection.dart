import 'package:my_reels/features/library/domain/gallery_models.dart';

/// Ready-made slices of the library that do not need a device folder.
enum SmartCollection {
  longVideos(
    'Long videos',
    'Three minutes or longer',
    'Big files that take up the most space',
  ),
  portraitVideos(
    'Portrait videos',
    'Shot vertically',
    'Ready to play full screen',
  ),
  thisWeek('This week', 'Added in the last 7 days', 'Fresh from your camera'),
  neverWatched('Never watched', 'No views yet', 'Clips you have not opened');

  const SmartCollection(this.label, this.subtitle, this.description);

  final String label;
  final String subtitle;
  final String description;

  static const Duration longThreshold = Duration(minutes: 3);

  bool matches(
    GalleryVideo video, {
    required Map<String, DateTime> lastWatched,
    DateTime? now,
  }) {
    switch (this) {
      case SmartCollection.longVideos:
        return video.duration >= longThreshold;
      case SmartCollection.portraitVideos:
        return video.height > 0 && video.height >= video.width;
      case SmartCollection.thisWeek:
        final reference = now ?? DateTime.now();
        return !video.createdAt.isBefore(
          reference.subtract(const Duration(days: 7)),
        );
      case SmartCollection.neverWatched:
        return !lastWatched.containsKey(video.id);
    }
  }
}
