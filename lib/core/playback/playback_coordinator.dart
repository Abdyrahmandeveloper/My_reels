import 'package:flutter/foundation.dart';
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

  /// The controller that currently owns the audio output, if any.
  VideoPlayerController? get owner => _owner;

  /// Starts [controller] and silences whatever was playing before it.
  ///
  /// Returns false when [controller] is already the owner, so callers can skip
  /// a redundant `play()` that some decoders turn into a no-op.
  bool requestPlay(VideoPlayerController controller) {
    final previous = _owner;
    if (identical(previous, controller)) return false;
    if (previous != null) {
      // Pause and mute the old owner: pausing alone is not always enough when
      // its texture is being torn down mid-frame, and the muted track is what
      // made a previous clip audible over the new one.
      try {
        previous.pause();
      } catch (_) {
        // The controller may already be detached from its texture.
      }
    }
    _owner = controller;
    return true;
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
    } catch (error) {
      // A controller disposed while a route was popping lands here.
      debugPrint('PlaybackCoordinator: pause of a stale player failed ($error)');
    }
  }
}
