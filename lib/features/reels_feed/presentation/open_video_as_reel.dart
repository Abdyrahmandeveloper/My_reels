import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/navigation/app_nav.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/reels_feed/presentation/reels_feed_notifier.dart';

/// Opens [videoId] inside the scrollable Reels feed.
void openVideoAsReel(
  WidgetRef ref, {
  required String videoId,
  String? folderId,
}) {
  ref
      .read(reelsFeedNotifierProvider.notifier)
      .focusClip(videoId, folderId: folderId);
  ref.read(appNavTabProvider.notifier).selectTab(AppNavTab.reels);
}

/// Same as [openVideoAsReel] for a video object.
void openGalleryVideo(
  WidgetRef ref,
  GalleryVideo video, {
  String? folderId,
}) {
  openVideoAsReel(ref, videoId: video.id, folderId: folderId);
}

/// Opens an album in the Reels feed. Only clips from that album are played.
void playFolderAsReels(
  WidgetRef ref,
  String folderId, {
  bool shuffle = false,
}) {
  ref
      .read(reelsFeedNotifierProvider.notifier)
      .openFolder(folderId, shuffle: shuffle);
  ref.read(appNavTabProvider.notifier).selectTab(AppNavTab.reels);
}
