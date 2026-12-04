import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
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
    this.muted = false,
    this.loop = true,
    this.showBackdrop = true,
    this.alwaysContain = false,
    this.enableTapToggle = true,
    this.onControllerReady,
    this.onTap,
  });

  final GalleryVideo video;
  final bool active;
  final bool muted;
  final bool loop;
  final bool showBackdrop;

  /// Letterbox every clip (used by the landscape player) instead of filling
  /// portrait videos edge to edge.
  final bool alwaysContain;
  final bool enableTapToggle;
  final ValueChanged<VideoPlayerController>? onControllerReady;
  final VoidCallback? onTap;

  @override
  State<GalleryVideoView> createState() => _GalleryVideoViewState();
}

class _GalleryVideoViewState extends State<GalleryVideoView>
    with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  bool _failed = false;
  bool _disposed = false;
  int _loadToken = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void didUpdateWidget(GalleryVideoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.video.id != widget.video.id) {
      _loadToken++;
      _disposeController();
      _failed = false;
      _load();
      return;
    }
    final controller = _controller;
    if (controller == null) return;
    if (oldWidget.active != widget.active) {
      if (widget.active) {
        controller.play();
      } else {
        controller.pause();
      }
    }
    if (oldWidget.muted != widget.muted) {
      controller.setVolume(widget.muted ? 0 : 1);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null) return;
    if (state == AppLifecycleState.resumed) {
      if (widget.active) controller.play();
    } else {
      controller.pause();
    }
  }

  Future<void> _load() async {
    final token = ++_loadToken;
    if (!widget.video.isPlayable) {
      if (mounted) setState(() => _failed = true);
      return;
    }
    try {
      final file = await widget.video.entity!.file;
      if (file == null) throw StateError('Video file is unavailable');
      final controller = VideoPlayerController.file(file);
      await controller.initialize();
      if (_disposed || !mounted || token != _loadToken) {
        await controller.dispose();
        return;
      }
      await controller.setLooping(widget.loop);
      await controller.setVolume(widget.muted ? 0 : 1);
      _controller = controller;
      setState(() {});
      widget.onControllerReady?.call(controller);
      if (widget.active) controller.play();
    } catch (_) {
      if (!mounted || token != _loadToken) return;
      setState(() => _failed = true);
    }
  }

  void _disposeController() {
    final controller = _controller;
    _controller = null;
    controller?.dispose();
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
      controller.pause();
    } else {
      controller.play();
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

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (widget.video.isPortrait && !widget.alwaysContain)
              MediaThumbnail(image: widget.video.thumbnail, decodeSize: 900)
            else ...[
              if (widget.showBackdrop)
                MediaBackdrop(image: widget.video.thumbnail),
              Center(
                child: MediaThumbnail(
                  image: widget.video.thumbnail,
                  fit: BoxFit.contain,
                  decodeSize: 1000,
                ),
              ),
            ],
            if (!_failed)
              const Center(
                child: SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
          ],
        ),
      );
    }

    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final size = value.size;
        final videoWidget = SizedBox(
          width: size.width,
          height: size.height,
          child: VideoPlayer(controller),
        );

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            _togglePlayback();
            if (widget.enableTapToggle) widget.onTap?.call();
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              if ((!widget.video.isPortrait || widget.alwaysContain) &&
                  widget.showBackdrop)
                MediaBackdrop(image: widget.video.thumbnail)
              else
                const ColoredBox(color: Color(0xFF0B0D10)),
              if (widget.video.isPortrait && !widget.alwaysContain)
                FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: videoWidget,
                )
              else
                Center(
                  child: AspectRatio(
                    aspectRatio: value.aspectRatio <= 0
                        ? 16 / 9
                        : value.aspectRatio,
                    child: videoWidget,
                  ),
                ),
              if (!value.isPlaying)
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
          ),
        );
      },
    );
  }
}
