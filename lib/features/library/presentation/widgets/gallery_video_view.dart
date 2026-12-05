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
class GalleryVideoView extends StatefulWidget {
  const GalleryVideoView({
    super.key,
    required this.video,
    this.active = true,
    this.paused = false,
    this.muted = false,
    this.loop = true,
    this.showBackdrop = true,
    this.alwaysContain = false,
    this.fillScreen = false,
    this.enableTapToggle = true,
    this.enableGestures = true,
    this.autoLoad = true,
    this.showLoadingIndicator = true,
    this.showPlayIcon = true,
    this.restartOnActivate = true,
    this.onControllerReady,
    this.onTap,
  });

  final GalleryVideo video;

  /// True while this clip is the one on screen.
  final bool active;

  /// True when the user tapped the clip to hold it on a frame.
  final bool paused;
  final bool muted;
  final bool loop;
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
  /// Offscreen Home cards use this so they do not initialize every video.
  final bool autoLoad;
  final bool showLoadingIndicator;

  /// Reels hides the play glyph so a swipe never flashes a pause button.
  final bool showPlayIcon;

  /// Coming back to a clip always starts it from the first frame.
  final bool restartOnActivate;
  final ValueChanged<VideoPlayerController>? onControllerReady;
  final VoidCallback? onTap;

  @override
  State<GalleryVideoView> createState() => _GalleryVideoViewState();
}

class _GalleryVideoViewState extends State<GalleryVideoView>
    with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  bool _failed = false;
  bool _loading = false;
  bool _disposed = false;
  bool _needsRestart = false;
  int _loadToken = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.autoLoad || widget.active) _load();
  }

  @override
  void didUpdateWidget(GalleryVideoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.video.id != widget.video.id) {
      _loadToken++;
      _disposeController();
      _failed = false;
      _loading = false;
      _needsRestart = false;
      if (widget.autoLoad || widget.active) _load();
      return;
    }
    final controller = _controller;
    if (controller == null) {
      if (widget.active && !_failed && !_loading) _load();
      return;
    }
    if (oldWidget.muted != widget.muted) {
      controller.setVolume(widget.muted ? 0 : 1);
    }

    if (oldWidget.active && !widget.active) {
      _needsRestart = widget.restartOnActivate;
    }

    final wasPlaying = oldWidget.active && !oldWidget.paused;
    final shouldPlay = widget.active && !widget.paused;
    if (!wasPlaying && shouldPlay) {
      if (_needsRestart) {
        _needsRestart = false;
        controller.seekTo(Duration.zero);
      }
      _play(controller);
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
    controller.pause();
    PlaybackCoordinator.instance.release(controller);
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
        if (widget.active && !widget.paused) _play(controller);
      case AppLifecycleState.inactive:
        return;
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        _pause(controller);
    }
  }

  Future<void> _load() async {
    if (_loading || _disposed) return;
    _loading = true;
    final token = ++_loadToken;
    if (!widget.video.isPlayable) {
      _loading = false;
      if (mounted) setState(() => _failed = true);
      return;
    }
    try {
      final preloaded = VideoPreloadCache.instance.take(widget.video.id);
      final VideoPlayerController controller;
      if (preloaded != null) {
        controller = preloaded;
      } else {
        final file = await widget.video.entity!.file;
        if (file == null) throw StateError('Video file is unavailable');
        final created = VideoPlayerController.file(file);
        await created.initialize();
        controller = created;
      }
      if (_disposed || !mounted || token != _loadToken) {
        await controller.dispose();
        return;
      }
      await controller.setLooping(widget.loop);
      await controller.setVolume(widget.muted ? 0 : 1);
      _controller = controller;
      _loading = false;
      setState(() {});
      widget.onControllerReady?.call(controller);
      if (widget.active && !widget.paused) _play(controller);
    } catch (_) {
      _loading = false;
      if (!mounted || token != _loadToken) return;
      setState(() => _failed = true);
    }
  }

  void _disposeController() {
    final controller = _controller;
    _controller = null;
    if (controller == null) return;
    PlaybackCoordinator.instance.release(controller);
    controller.dispose();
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
