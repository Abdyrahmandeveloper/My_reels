import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:my_reels/core/playback/playback_coordinator.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/video_preload_cache.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:video_player/video_player.dart';

/// Plays a device video and exposes its controller so callers can drive their
/// own scrubber. Falls back to the thumbnail when playback is unavailable
/// (demo library, desktop, iCloud-only asset).
///
/// Starting a clip is deliberately defensive: a fast swipe can hand a page a
/// controller whose decoder is still warming up, and `play()` before the
/// texture is attached silently does nothing (the clip stays on its poster
/// while the previous one is already paused). Every start therefore seeks,
/// waits for the frame, calls `play()` and verifies a moment later that the
/// clip is really running — retrying once instead of leaving a dead page.
class GalleryVideoView extends StatefulWidget {
  const GalleryVideoView({
    super.key,
    required this.video,
    this.active = true,
    this.paused = false,
    this.muted = false,
    this.loop = true,
    this.speed = 1.0,
    this.showBackdrop = true,
    this.alwaysContain = false,
    this.fillScreen = false,
    this.enableTapToggle = true,
    this.enableGestures = true,
    this.autoLoad = true,
    this.showLoadingIndicator = true,
    this.showRetryBadge = true,
    this.showPlayIcon = true,
    this.restartOnActivate = true,
    this.releaseWhenIdle = true,
    this.initialPosition,
    this.onControllerReady,
    this.onTap,
  });

  final GalleryVideo video;

  /// True while this clip is the one on screen.
  final bool active;

  /// True when the user tapped the clip to hold it on a frame.
  final bool paused;
  final bool muted;

  /// Repeats the clip forever (the reel options sheet can turn this off).
  final bool loop;

  /// Playback rate applied live, so a speed change in the options sheet is
  /// audible on the clip that is already playing.
  final double speed;

  final bool showBackdrop;

  /// Letterbox every clip (used by the landscape player) instead of filling
  /// portrait videos edge to edge.
  final bool alwaysContain;

  /// Full-screen Reels playback: every clip fills the viewport.
  final bool fillScreen;
  final bool enableTapToggle;

  /// When false the caller owns tap/double-tap handling (used by Reels).
  final bool enableGestures;

  /// When false the controller is only created after [active] becomes true.
  /// Reels uses this so offscreen pages never hold a decoder.
  final bool autoLoad;
      final bool showLoadingIndicator;

    /// The story sits under its own tap layer, so a badge there could never be
    /// tapped: it hides the badge and lets the player retry on its own.
    final bool showRetryBadge;

    /// Reels hides the play glyph so a swipe never flashes a pause button.
  final bool showPlayIcon;

  /// Coming back to a clip always starts it from the first frame.
  final bool restartOnActivate;

  /// Frees the decoder a moment after the clip stops being the one on screen.
  /// A phone only has a few decoders, and holding every clip that was once on
  /// screen is what makes the next screen fail to open its video.
  final bool releaseWhenIdle;

  /// Where a freshly loaded player starts (the landscape player resumes the
  /// second the portrait reel was on instead of jumping back to the start).
  final Duration? initialPosition;
  final ValueChanged<VideoPlayerController>? onControllerReady;
  final VoidCallback? onTap;

  @override
  State<GalleryVideoView> createState() => _GalleryVideoViewState();
}

class _GalleryVideoViewState extends State<GalleryVideoView>
    with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  Timer? _verifyTimer;
  Timer? _retryTimer;
  bool _failed = false;
  bool _loading = false;
  bool _disposed = false;
  bool _needsRestart = false;
  int _loadToken = 0;
  int _retryDelayMs = 400;
  Timer? _idleTimer;

  /// The clip that is being opened right now, and a clip that arrived while
  /// another one was still opening. Without the queue the new clip was
  /// dropped silently and its page stayed on the poster forever.
  String? _loadingId;
  bool _reloadPending = false;

  /// The clip id this view claimed in the preload cache. It is released by the
  /// id it was claimed with, not by the clip that is showing now.
  String? _claimedId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.autoLoad || widget.active) _load();
  }

  @override
  void didUpdateWidget(GalleryVideoView oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.active && !widget.active) {
      _scheduleIdleRelease();
    } else if (!oldWidget.active && widget.active) {
      _idleTimer?.cancel();
    }
    if (oldWidget.video.id != widget.video.id) {
      _loadToken++;
      _retryTimer?.cancel();
      _disposeController();
      _failed = false;
      _needsRestart = true;
      _retryDelayMs = 400;
      // `_loading` is not cleared here: a previous clip may still be opening.
      // _load() queues this clip and starts it the moment that one ends.
      if (widget.autoLoad || widget.active) _load();
      return;
    }

    final controller = _controller;
    if (controller == null) {
      // A clip whose first load failed (or that was only built offscreen) gets
      // another chance as soon as it becomes the visible page.
      final becameActive = widget.active && !oldWidget.active;
      if ((widget.autoLoad || widget.active) &&
          !_loading &&
          (!_failed || becameActive)) {
        _failed = false;
        _load();
      }
      return;
    }

    if (oldWidget.muted != widget.muted) {
      _setVolume(controller, widget.muted);
    }
    if (oldWidget.speed != widget.speed) {
      _setSpeed(controller, widget.speed);
    }
    if (oldWidget.loop != widget.loop) {
      _setLooping(controller, widget.loop);
    }

    if (oldWidget.active && !widget.active) {
      _needsRestart = widget.restartOnActivate;
    }

    final wasPlaying = oldWidget.active && !oldWidget.paused;
    final shouldPlay = widget.active && !widget.paused;
    if (!wasPlaying && shouldPlay) {
      _startPlayback(restart: _needsRestart);
    } else if (wasPlaying && !shouldPlay) {
      _pause(controller);
    }
  }

  /// Only one gallery player may own the audio output, so every start goes
  /// through the coordinator and every stop releases ownership.
  void _play(VideoPlayerController controller) {
    PlaybackCoordinator.instance.requestPlay(controller);
    controller.play();
  }

  void _pause(VideoPlayerController controller) {
    _verifyTimer?.cancel();
    try {
      controller.pause();
    } catch (_) {
      // The controller may be mid-teardown.
    }
    PlaybackCoordinator.instance.release(controller);
  }

  void _setVolume(VideoPlayerController controller, bool muted) {
    try {
      controller.setVolume(muted ? 0 : 1);
    } catch (_) {
      // Controller already detached.
    }
  }

  void _setSpeed(VideoPlayerController controller, double speed) {
    try {
      controller.setPlaybackSpeed(speed);
    } catch (_) {
      // Controller already detached.
    }
  }

  void _setLooping(VideoPlayerController controller, bool loop) {
    try {
      controller.setLooping(loop);
    } catch (_) {
      // Controller already detached.
    }
  }

  /// Starts the clip from its first frame (or resumes it) and makes sure it
  /// really plays. Seeking first matters: after a non-looping clip reached its
  /// end, `play()` alone leaves the player parked on the last frame.
  Future<void> _startPlayback({bool restart = false}) async {
    final controller = _controller;
    if (controller == null) return;
    _needsRestart = false;

    final value = controller.value;
    final atEnd =
        value.duration > Duration.zero &&
        value.position >= value.duration - const Duration(milliseconds: 150);
    try {
      if (restart || atEnd) {
        await controller.seekTo(Duration.zero);
      }
    } catch (_) {
      // A seek on a disposed controller is harmless; playback continues.
    }

    if (!mounted || _disposed) return;
    if (!identical(controller, _controller)) return;
    if (!widget.active || widget.paused) return;
    _play(controller);
    _verifyPlayback(controller);
  }

  /// `play()` can be dropped while the decoder is still attaching its texture
  /// (common right after a swipe or right after a clip was removed from the
  /// feed). A retry a moment later is what turns the \"clip never opens until I
  /// pause and resume\" state into a playing clip.
  ///
  /// `isPlaying` alone is not proof that anything is on screen: a player whose
  /// first `play()` was dropped still reports playing while the texture shows
  /// the poster. The retry therefore also checks that the position moved.
  void _verifyPlayback(VideoPlayerController controller) {
    _verifyTimer?.cancel();
    final startedAt = controller.value.position;
    var retried = false;

    void check() {
      if (!mounted || _disposed) return;
      if (!identical(controller, _controller)) return;
      if (!widget.active || widget.paused) return;
      final value = controller.value;
      if (!value.isInitialized || value.hasError) return;
      // A moved position is the only real proof that the decoder is running.
      if (value.position != startedAt) return;
      if (retried) return;
      retried = true;
      // No seek here: seeking re-displayed the first frames of the clip. Only
      // a stopped player needs a second play() call, and only once.
      _play(controller);
      _verifyTimer = Timer(const Duration(milliseconds: 320), check);
    }

    _verifyTimer = Timer(const Duration(milliseconds: 300), check);
  }

  /// Pulling down the notification shade or a quick-settings panel reports
  /// `inactive`; the video keeps playing so it never jumps to a stop. Only a
  /// real background (`paused`/`hidden`) pauses playback.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null) return;
    switch (state) {
      case AppLifecycleState.resumed:
        if (widget.active && !widget.paused) _startPlayback();
      case AppLifecycleState.inactive:
        return;
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        _pause(controller);
    }
  }

  Future<void> _load() async {
    if (_disposed) return;
    if (_loading) {
      // Another clip is still opening. Queue this one instead of dropping it.
      if (_loadingId != widget.video.id) _reloadPending = true;
      return;
    }
    if (!widget.video.isPlayable) {
      // Demo library / desktop: there is no file to decode, so show the
      // poster. The rebuild is deferred because this can run from initState.
      if (mounted && !_failed) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _failed) return;
          setState(() => _failed = true);
        });
      }
      return;
    }
    _loading = true;
    _loadingId = widget.video.id;
    final token = ++_loadToken;
    var adopted = false;
    VideoPlayerController? created;
    try {
      // Waiting for a preload that is already opening this file avoids a
      // second decoder for the same clip, which is what fails on phones with
      // a small number of hardware decoders.
      final preloaded = await VideoPreloadCache.instance.takeOrWait(
        widget.video.id,
      );
      if (preloaded != null && (_disposed || !mounted || token != _loadToken)) {
        _loading = false;
        try {
          await preloaded.dispose();
        } catch (_) {
          // Already detached.
        }
        return;
      }
      final VideoPlayerController controller;
      if (preloaded != null &&
          preloaded.value.isInitialized &&
          !preloaded.value.hasError) {
        controller = preloaded;
      } else {
        if (preloaded != null) {
          // A warm player can still be unusable (its decoder was released
          // while it waited in the cache). Drop it and open the file again.
          try {
            await preloaded.dispose();
          } catch (_) {
            // Already detached.
          }
        }
        created = await _openController(widget.video);
        controller = created;
      }
      if (_disposed || !mounted || token != _loadToken) {
        _loading = false;
        await controller.dispose();
        created = null;
        return;
      }
      await controller.setLooping(widget.loop);
      await controller.setVolume(widget.muted ? 0 : 1);
      await controller.setPlaybackSpeed(widget.speed);
      final startAt = widget.initialPosition;
      if (startAt != null && startAt > Duration.zero) {
        // Resuming from portrait into landscape must not restart the clip.
        try {
          await controller.seekTo(startAt);
        } catch (_) {
          // The decoder may reject a seek right after initializing.
        }
      }
      if (_disposed || !mounted || token != _loadToken) {
        _loading = false;
        await controller.dispose();
        created = null;
        return;
      }
      _controller = controller;
      adopted = true;
      VideoPreloadCache.instance.claim(widget.video.id);
      _claimedId = widget.video.id;
      _loading = false;
      _failed = false;
      _retryDelayMs = 400;
      setState(() {});
      widget.onControllerReady?.call(controller);
      if (widget.active && !widget.paused) {
        _startPlayback(restart: _needsRestart);
      } else {
        _pause(controller);
      }
    } catch (error) {
      _loading = false;
      if (_disposed || !mounted || token != _loadToken) return;
      debugPrint(
        'GalleryVideoView: could not open ${widget.video.fileName} ($error)',
      );
      setState(() => _failed = true);
      _scheduleRetry();
    } finally {
      final local = created;
      if (!adopted && local != null) {
        try {
          await local.dispose();
        } catch (_) {
          // Already detached.
        }
      }
      _loadingId = null;
      // A clip that arrived during this load starts now.
      if (_reloadPending && mounted && !_disposed) {
        _reloadPending = false;
        _load();
      }
    }
  }

  /// Opens one clip. Camera videos are often large, and the gallery plugin
  /// copies some of those into a cache folder first. When that copy fails the
  /// original file still plays, so both are tried before giving up.
  Future<VideoPlayerController> _openController(GalleryVideo video) async {
    final entity = video.entity!;
    Object? lastError;
    for (final source in <Future<File?> Function()>[
      () => entity.file,
      () => entity.originFile,
    ]) {
      VideoPlayerController? controller;
      try {
        final file = await source();
        if (file == null) continue;
        controller = VideoPlayerController.file(file);
        await controller.initialize();
        return controller;
      } catch (error) {
        lastError = error;
        try {
          await controller?.dispose();
        } catch (_) {
          // Already detached.
        }
      }
    }
    throw StateError('This video could not be opened ($lastError)');
  }

  /// A decoder can be busy for a moment while another clip is released. The
  /// visible clip therefore retries on its own with a growing delay, because
  /// the story overlay sits above this view and never lets a tap reach a
  /// "Tap to retry" badge.
  void _scheduleRetry() {
    _retryTimer?.cancel();
    final delay = _retryDelayMs;
    _retryDelayMs = math.min(_retryDelayMs * 2, 5000);
    // After a couple of failed opens the phone is probably out of decoders:
    // give the warm players back before the next try.
    if (delay >= 1600) VideoPreloadCache.instance.clear();
    _retryTimer = Timer(Duration(milliseconds: delay), () {
      if (!mounted || _disposed || _loading || !widget.active) return;
      setState(() => _failed = false);
      _load();
    });
  }

  /// Gives the decoder back once the clip has been off screen for a moment.
  /// Coming back reloads it, which is cheap next to a screen that cannot open
  /// its video at all.
  void _scheduleIdleRelease() {
    _idleTimer?.cancel();
    if (!widget.releaseWhenIdle) return;
    _idleTimer = Timer(const Duration(milliseconds: 2500), () {
      if (!mounted || _disposed || widget.active) return;
      _loadToken++;
      _disposeController();
      setState(() {});
    });
  }

  /// A direct tap on the badge (Reels and the home cards) retries at once.
  void _retryNow() {
    _retryTimer?.cancel();
    _retryDelayMs = 400;
    if (_loading || _disposed) return;
    setState(() => _failed = false);
    _load();
  }

  void _disposeController() {
    final controller = _controller;
    _controller = null;
    _verifyTimer?.cancel();
    VideoPreloadCache.instance.releaseClaim(_claimedId ?? widget.video.id);
    _claimedId = null;
    if (controller == null) return;
    PlaybackCoordinator.instance.release(controller);
    try {
      controller.dispose();
    } catch (_) {
      // Disposing a detached controller is a no-op we do not care about.
    }
  }

  void _togglePlayback() {
    if (!widget.enableTapToggle) {
      widget.onTap?.call();
      return;
    }
    final controller = _controller;
    if (controller == null) {
      widget.onTap?.call();
      return;
    }
    if (controller.value.isPlaying) {
      _pause(controller);
    } else {
      _play(controller);
    }
    setState(() {});
  }

  @override
  void dispose() {
    _disposed = true;
    _loadToken++;
    _verifyTimer?.cancel();
    _retryTimer?.cancel();
    _idleTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _disposeController();
    super.dispose();
  }

  /// The real decoded size decides whether a clip is portrait, so clips whose
  /// metadata reports a flipped width/height still fill the screen.
  bool _isPortraitValue(VideoPlayerValue value) {
    final size = value.size;
    if (size.width <= 0 || size.height <= 0) return widget.video.isPortrait;
    return size.height >= size.width;
  }

  Widget _loadingSurface() {
    // Reels and the landscape player letterbox every clip: the poster has to
    // use the same geometry so the first frame never jumps in size.
    final cover =
        !widget.alwaysContain && (widget.fillScreen || widget.video.isPortrait);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (cover)
          MediaThumbnail(image: widget.video.thumbnail, decodeSize: 900)
        else ...[
          if (widget.showBackdrop) MediaBackdrop(image: widget.video.thumbnail),
          Center(
            child: MediaThumbnail(
              image: widget.video.thumbnail,
              fit: BoxFit.contain,
              decodeSize: 1000,
            ),
          ),
        ],
        if (widget.showLoadingIndicator && !_failed)
          const Center(
            child: SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        if (widget.showLoadingIndicator && widget.showRetryBadge && _failed)
          Center(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _retryNow,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.refresh_rounded, size: 16, color: Colors.white),
                    SizedBox(width: 6),
                    Text(
                      'Tap to retry',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _videoSurface(VideoPlayerValue value) {
    final size = value.size;
    final videoWidget = SizedBox(
      width: size.width,
      height: size.height,
      child: VideoPlayer(_controller!),
    );
    final cover =
        !widget.alwaysContain && (widget.fillScreen || _isPortraitValue(value));

    return Stack(
      fit: StackFit.expand,
      children: [
        if (!cover && widget.showBackdrop)
          MediaBackdrop(image: widget.video.thumbnail)
        else if (cover)
          // Keep the poster frame under the video so the first decoded frame
          // fades in instead of a dark rectangle while the decoder warms up.
          MediaThumbnail(image: widget.video.thumbnail, decodeSize: 900)
        else
          const ColoredBox(color: Color(0xFF0B0D10)),
        if (cover)
          FittedBox(
            fit: BoxFit.cover,
            clipBehavior: Clip.hardEdge,
            child: videoWidget,
          )
        else
          Center(
            child: AspectRatio(
              aspectRatio: value.aspectRatio <= 0 ? 16 / 9 : value.aspectRatio,
              child: videoWidget,
            ),
          ),
        if (widget.showPlayIcon && !value.isPlaying)
          Center(
            child: ClipOval(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Container(
                  width: 64,
                  height: 64,
                  color: Colors.black.withValues(alpha: 0.35),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    size: 36,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _withGestures(Widget child) {
    if (!widget.enableGestures) return child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        _togglePlayback();
        if (widget.enableTapToggle) widget.onTap?.call();
      },
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return _withGestures(_loadingSurface());
    }

    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, _) => _withGestures(_videoSurface(value)),
    );
  }
}
