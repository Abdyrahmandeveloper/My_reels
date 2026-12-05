import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/features/library/presentation/library_notifier.dart';
import 'package:my_reels/features/video_actions/domain/video_action_models.dart';
import 'package:share_plus/share_plus.dart';

/// Opens the system share sheet with the real video file.
Future<void> shareVideoFile(
  BuildContext context,
  WidgetRef ref,
  VideoFileInfo info,
) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final video = ref.read(libraryProvider).library?.videoById(info.id);
  final entity = video?.entity;

  if (entity == null) {
    messenger?.showSnackBar(
      const SnackBar(content: Text('This clip is not stored on this device.')),
    );
    return;
  }

  try {
    final file = await entity.file;
    if (file == null) throw StateError('Video file is unavailable');
    try {
      await _sharePath(file, info.fileName);
    } catch (_) {
      // Some gallery paths cannot be exposed directly; hand the share sheet a
      // private copy inside the app cache instead.
      final copy = await _copyToCache(file, info.fileName);
      await _sharePath(copy, info.fileName);
    }
  } catch (error) {
    messenger?.showSnackBar(
      SnackBar(content: Text('Could not share ${info.fileName}.')),
    );
  }
}

Future<void> _sharePath(File file, String name) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: 'video/mp4', name: name)],
      text: name,
      subject: name,
      title: 'Share $name',
    ),
  );
}

Future<File> _copyToCache(File source, String fileName) async {
  final directory = Directory('${Directory.systemTemp.path}/my_reels_share');
  if (!await directory.exists()) {
    await directory.create(recursive: true);
  }
  final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '_');
  final target = File(
    '${directory.path}/${DateTime.now().millisecondsSinceEpoch}_$safeName',
  );
  return source.copy(target.path);
}
