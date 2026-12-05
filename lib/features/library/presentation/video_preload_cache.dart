import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:video_player/video_player.dart';

/// Keeps the players of the clips next to the one on screen initialized, so a
/// swipe in Reels lands on a ready video instead of a dark frame while
/// `video_player` opens and decodes the file.
///
/// A controller is handed over to the widget that starts playing it: whoever
/// calls [take] owns it and is responsible for disposing it.
class VideoPreloadCache {
  VideoPreloadCache._();

  static final VideoPreloadCache instance = VideoPreloadCache._();

  /// Two clips ahead plus one behind is enough for fast swiping without
  /// holding a whole folder's worth of decoders in memory.
  static const int _maxEntries = 3;

  final LinkedHashMap<String, VideoPlayerController> _ready =
      LinkedHashMap<String, VideoPlayerController>();
  final Set<String> _inFlight = <String>{};

  bool isReady(String videoId) => _ready.containsKey(videoId);

  /// Removes and returns a warm controller for [videoId], or null when the
  /// clip still has to be loaded from scratch.
  VideoPlayerController? take(String videoId) => _ready.remove(videoId);

  Future<void> preload(GalleryVideo video, {bool muted = false}) async {
    if (!video.isPlayable ||
        _ready.containsKey(video.id) ||
        _inFlight.contains(video.id)) {
      return;
    }
    _inFlight.add(video.id);
    VideoPlayerController? controller;
    try {
      final file = await video.entity!.file;
      if (file == null) return;
      controller = VideoPlayerController.file(file);
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(muted ? 0 : 1);

      _ready[video.id] = controller;
      while (_ready.length > _maxEntries) {
        final oldestId = _ready.keys.first;
        if (oldestId == video.id) break;
        final oldest = _ready.remove(oldestId);
        await oldest?.dispose();
      }
    } catch (error) {
      debugPrint('VideoPreloadCache: could not preload ${video.id} ($error)');
      final created = controller;
      if (created != null && !_ready.containsValue(created)) {
        await created.dispose();
      }
    } finally {
      _inFlight.remove(video.id);
    }
  }

  /// Drops the cached controller for [videoId] (for example after the clip was
  /// deleted), disposing it when it was never used.
  Future<void> forget(String videoId) async {
    final controller = _ready.remove(videoId);
    await controller?.dispose();
  }

  Future<void> clear() async {
    final controllers = _ready.values.toList(growable: false);
    _ready.clear();
    for (final controller in controllers) {
      await controller.dispose();
    }
  }
}
