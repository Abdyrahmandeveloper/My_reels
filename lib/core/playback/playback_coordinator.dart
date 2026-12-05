import 'package:video_player/video_player.dart';

/// Keeps exactly one gallery player playing at a time.
///
/// Widgets can end up alive off screen (IndexedStack tabs, cached PageView
/// pages, pushed routes). Relying only on `active` flags can leave an audio
/// track running from a screen the user already left, so every play request
/// goes through here: the previous owner is paused before the next clip
/// starts, and leaving a tab or pushing a full-screen route pauses the owner.
class PlaybackCoordinator {
  PlaybackCoordinator._();

  static final PlaybackCoordinator instance = PlaybackCoordinator._();

  VideoPlayerController? _owner;

  /// Starts [controller] and silences whatever was playing before it.
  void requestPlay(VideoPlayerController controller) {
    final previous = _owner;
    if (identical(previous, controller)) return;
    if (previous != null) {
      try {
        previous.pause();
      } catch (_) {
        // The controller may already be detached from its texture.
      }
    }
    _owner = controller;
  }

  /// Gives up ownership without touching the controller (it was paused or
  /// disposed by its own widget).
  void release(VideoPlayerController controller) {
    if (identical(_owner, controller)) _owner = null;
  }

  /// Stops the current player. Called when the app leaves the surface that
  /// owns playback, so no audio survives a tab switch or a pushed route.
  void pauseAll() {
    final owner = _owner;
    _owner = null;
    if (owner == null) return;
    try {
      owner.pause();
    } catch (_) {
      // Controller already disposed.
    }
  }
}
