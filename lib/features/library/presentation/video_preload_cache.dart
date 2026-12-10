import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:video_player/video_player.dart';

/// Keeps the players of the clips next to the one on screen initialized, so a
/// swipe in Reels lands on a ready video instead of a dark frame while
/// `video_player` opens and decodes the file.
///
/// A controller is handed over to the widget that starts playing it: whoever
/// calls [take] owns it and is responsible for disposing it. Every entry is
/// removed before it is disposed, so a player can never be disposed while a
/// page is still using it.
class VideoPreloadCache {
  VideoPreloadCache._();

  static final VideoPreloadCache instance = VideoPreloadCache._();

  /// One clip ahead and one behind is enough for a fast swipe. Keeping the
  /// cache small matters: Android only exposes a handful of hardware decoders,
  /// and holding too many initialized players is what made some clips stay on
  /// a black frame until the user paused and resumed them.
  static const int _maxEntries = 2;

  final LinkedHashMap<String, VideoPlayerController> _ready =
      LinkedHashMap<String, VideoPlayerController>();
  final Set<String> _inFlight = <String>{};

  /// Clips that already have a live player somewhere in the widget tree. A
  /// second decoder for the same file is wasted (and the extra hardware
  /// decoder is exactly what fails on some phones), so preloading skips them.
  final Set<String> _claimed = <String>{};

  bool isReady(String videoId) => _ready.containsKey(videoId);

  /// Marks [videoId] as owned by a visible page.
  void claim(String videoId) => _claimed.add(videoId);

  /// Frees [videoId] again once its page is gone.
  void releaseClaim(String videoId) => _claimed.remove(videoId);

  /// Removes and returns a warm controller for [videoId], or null when the
  /// clip still has to be loaded from scratch.
  VideoPlayerController? take(String videoId) => _ready.remove(videoId);

  /// Takes the warm controller for [videoId], or waits a short moment for a
  /// preload that is already opening the same file.
  ///
  /// Opening a second decoder for a clip that is being warmed up is what fails
  /// on phones that only expose a few hardware decoders, so a page waits for
  /// the preload instead of racing it.
  Future<VideoPlayerController?> takeOrWait(
    String videoId, {
    Duration timeout = const Duration(milliseconds: 900),
  }) async {
    final ready = _ready.remove(videoId);
    if (ready != null) return ready;
    if (!_inFlight.contains(videoId)) return null;
    final deadline = DateTime.now().add(timeout);
    while (_inFlight.contains(videoId) && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 40));
    }
    return _ready.remove(videoId);
  }

  Future<void> preload(GalleryVideo video, {bool muted = false}) async {
    if (!video.isPlayable ||
        _ready.containsKey(video.id) ||
        _inFlight.contains(video.id) ||
        _claimed.contains(video.id)) {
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

      // The clip may have been taken by a page while we were initializing.
      if (_ready.containsKey(video.id)) return;
      _ready[video.id] = controller;
      controller = null;
      final stale = <VideoPlayerController>[];
      while (_ready.length > _maxEntries) {
        final oldestId = _ready.keys.first;
        if (oldestId == video.id) break;
        final oldest = _ready.remove(oldestId);
        if (oldest != null) stale.add(oldest);
      }
      for (final old in stale) {
        try {
          await old.dispose();
        } catch (error) {
          debugPrint('VideoPreloadCache: dispose failed ($error)');
        }
      }
    } catch (error) {
      debugPrint('VideoPreloadCache: could not preload ${video.id} ($error)');
    } finally {
      _inFlight.remove(video.id);
      final created = controller;
      if (created != null && !_ready.containsValue(created)) {
        try {
          await created.dispose();
        } catch (_) {
          // Already detached.
        }
      }
    }
  }

  /// Drops the cached controller for [videoId] (for example after the clip was
  /// deleted), disposing it when it was never used.
  Future<void> forget(String videoId) async {
    final controller = _ready.remove(videoId);
    _claimed.remove(videoId);
    if (controller == null) return;
    try {
      await controller.dispose();
    } catch (error) {
      debugPrint('VideoPreloadCache: dispose failed ($error)');
    }
  }

  Future<void> clear() async {
    final controllers = _ready.values.toList(growable: false);
    _ready.clear();
    _claimed.clear();
    for (final controller in controllers) {
      try {
        await controller.dispose();
      } catch (error) {
        debugPrint('VideoPreloadCache: dispose failed ($error)');
      }
    }
  }
}
