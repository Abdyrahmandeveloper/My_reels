import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';

/// Renders a gallery thumbnail (or a bundled demo image) at a small decode
/// size so large libraries scroll smoothly.
class MediaThumbnail extends StatelessWidget {
  const MediaThumbnail({
    super.key,
    required this.image,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.decodeSize = 400,
    this.alignment = Alignment.center,
  });

  final MediaImage image;
  final BoxFit fit;
  final double? width;
  final double? height;
  final int decodeSize;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final entity = image.entity;
    if (entity == null) {
      return Image.asset(
        image.asset ?? 'assets/images/post_bigsur.png',
        fit: fit,
        width: width,
        height: height,
        alignment: alignment,
        cacheWidth: decodeSize,
      );
    }

    return Image(
      image: AssetEntityImageProvider(
        entity,
        isOriginal: false,
        thumbnailSize: ThumbnailSize.square(decodeSize),
      ),
      fit: fit,
      width: width,
      height: height,
      alignment: alignment,
      gaplessPlayback: true,
      errorBuilder: (context, error, stackTrace) => const ColoredBox(
        color: Color(0xFF1A1D21),
        child: Center(
          child: Icon(Icons.videocam_off_outlined, color: Color(0xFF6B7280)),
        ),
      ),
    );
  }
}

/// Blurred, darkened backdrop used behind landscape videos so they never get
/// cropped and still fill the screen.
class MediaBackdrop extends StatelessWidget {
  const MediaBackdrop({super.key, required this.image, this.blur = 28});

  final MediaImage image;
  final double blur;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Transform.scale(
            scale: 1.12,
            child: MediaThumbnail(image: image, decodeSize: 220),
          ),
        ),
        const ColoredBox(color: Color(0x99000000)),
      ],
    );
  }
}
