import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:photo_manager/photo_manager.dart';

enum GalleryPermissionOutcome { granted, limited, denied }

class GalleryLoadResult {
  const GalleryLoadResult({
    this.library,
    this.permission = GalleryPermissionOutcome.granted,
    this.error,
  });

  final GalleryLibrary? library;
  final GalleryPermissionOutcome permission;
  final Object? error;

  bool get isSuccess => library != null;
}

typedef ScanProgressCallback = void Function(GalleryScanProgress progress);

/// Reads every video on the device, grouped by the albums they belong to.
///
/// On desktop (or when the gallery plugin is missing) it returns a small demo
/// library built from bundled assets so the UI stays usable.
class GalleryRepository {
  static const int _pageSize = 200;

  bool get _isDeviceSupported {
    if (kIsWeb) return false;
    return Platform.isAndroid || Platform.isIOS || Platform.isMacOS;
  }

  Future<GalleryLoadResult> load({
    required ScanProgressCallback onProgress,
  }) async {
    if (!_isDeviceSupported) {
      return _loadDemo(onProgress);
    }

    try {
      onProgress(
        const GalleryScanProgress(
          stage: GalleryScanStage.permission,
          label: 'Checking gallery access',
        ),
      );

      final permission = await PhotoManager.requestPermissionExtend(
        requestOption: const PermissionRequestOption(
          androidPermission: AndroidPermission(
            type: RequestType.video,
            mediaLocation: false,
          ),
        ),
      );
      if (!permission.hasAccess) {
        return GalleryLoadResult(
          permission: permission.isLimited
              ? GalleryPermissionOutcome.limited
              : GalleryPermissionOutcome.denied,
        );
      }

      return await _scanDevice(permission, onProgress);
    } catch (error) {
      // A missing plugin (desktop) still deserves a working preview.
      if (!_isDeviceSupported) {
        return _loadDemo(onProgress);
      }
      return GalleryLoadResult(error: error);
    }
  }

  Future<GalleryLoadResult> _scanDevice(
    PermissionState permission,
    ScanProgressCallback onProgress,
  ) async {
    onProgress(
      const GalleryScanProgress(
        stage: GalleryScanStage.folders,
        label: 'Reading folders',
      ),
    );

    final filter = FilterOptionGroup(
      orders: const [OrderOption(type: OrderOptionType.createDate, asc: false)],
      videoOption: const FilterOption(needTitle: true),
    );

    final paths = await PhotoManager.getAssetPathList(
      type: RequestType.video,
      onlyAll: false,
      hasAll: true,
      filterOption: filter,
    );

    final albums = [
      for (final path in paths)
        if (!path.isAll) path,
    ];

    final albumCounts = <AssetPathEntity, int>{};
    final discovered = <String>[];
    for (final album in albums) {
      int count;
      try {
        count = await album.assetCountAsync;
      } catch (_) {
        count = 0;
      }
      if (count <= 0) continue;
      albumCounts[album] = count;
      discovered.add(album.name);
      onProgress(
        GalleryScanProgress(
          stage: GalleryScanStage.folders,
          label: 'Found ${discovered.length} folders',
          completed: discovered.length,
          total: albums.length,
          folderCount: discovered.length,
          discoveredFolders: List<String>.unmodifiable(discovered),
        ),
      );
    }

    final totalAssets = albumCounts.values.fold<int>(
      0,
      (sum, count) => sum + count,
    );
    var scanned = 0;

    // assetId -> mutable scan result
    final videos = <String, GalleryVideo>{};
    final albumOrder = <String, int>{};
    for (var i = 0; i < albumCounts.length; i++) {
      albumOrder[albumCounts.keys.elementAt(i).id] = i;
    }

    for (final entry in albumCounts.entries) {
      final album = entry.key;
      final count = entry.value;
      var page = 0;
      var read = 0;

      while (read < count) {
        List<AssetEntity> assets;
        try {
          assets = await album.getAssetListPaged(page: page, size: _pageSize);
        } catch (_) {
          break;
        }
        if (assets.isEmpty) break;

        for (final asset in assets) {
          read++;
          scanned++;
          final existing = videos[asset.id];
          if (existing == null) {
            videos[asset.id] = _mapAsset(asset, album);
          } else if (!existing.folderIds.contains(album.id)) {
            videos[asset.id] = GalleryVideo(
              id: existing.id,
              fileName: existing.fileName,
              folderIds: List<String>.unmodifiable([
                ...existing.folderIds,
                album.id,
              ]),
              folderName: existing.folderName,
              folderPath: existing.folderPath,
              createdAt: existing.createdAt,
              duration: existing.duration,
              width: existing.width,
              height: existing.height,
              sizeBytes: existing.sizeBytes,
              entity: existing.entity,
              assetPath: existing.assetPath,
            );
          }
        }

        page++;
        onProgress(
          GalleryScanProgress(
            stage: GalleryScanStage.videos,
            label: 'Scanning ${album.name}',
            completed: scanned,
            total: totalAssets,
            folderCount: albumCounts.length,
            discoveredFolders: List<String>.unmodifiable(discovered),
          ),
        );
      }
    }

    onProgress(
      GalleryScanProgress(
        stage: GalleryScanStage.finalizing,
        label: 'Building your feed',
        completed: scanned,
        total: totalAssets <= 0 ? scanned : totalAssets,
        folderCount: albumCounts.length,
        discoveredFolders: List<String>.unmodifiable(discovered),
      ),
    );

    final allVideos = sortGalleryVideos(videos.values, newestFirst: true);
    if (allVideos.isEmpty) {
      return GalleryLoadResult(
        permission: permission.isLimited
            ? GalleryPermissionOutcome.limited
            : GalleryPermissionOutcome.granted,
        library: GalleryLibrary(
          folders: const [],
          videos: const [],
          scannedAt: DateTime.now(),
          isDemo: false,
        ),
      );
    }

    final folders = <GalleryFolder>[];
    final covers = <String, GalleryVideo>{};
    for (final video in allVideos) {
      for (final folderId in video.folderIds) {
        covers.putIfAbsent(folderId, () => video);
      }
    }

    for (final entry in albumCounts.entries) {
      final album = entry.key;
      final cover = covers[album.id] ?? _firstVideoOf(allVideos, album.id);
      final videosInAlbum = [
        for (final video in allVideos)
          if (video.folderIds.contains(album.id)) video,
      ];
      final bytes = videosInAlbum.fold<int>(
        0,
        (sum, video) => sum + video.sizeBytes,
      );
      folders.add(
        GalleryFolder(
          id: album.id,
          name: album.name,
          path: cover?.folderPath ?? album.name,
          videoCount: videosInAlbum.length,
          totalBytes: bytes,
          updatedAt: videosInAlbum.firstOrNull?.createdAt ?? DateTime.now(),
          cover: cover,
        ),
      );
    }

    folders.sort((a, b) {
      final byCount = b.videoCount.compareTo(a.videoCount);
      if (byCount != 0) return byCount;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    final newest = allVideos.first;
    folders.insert(
      0,
      GalleryFolder(
        id: 'all',
        name: 'All Videos',
        path: 'Device library',
        videoCount: allVideos.length,
        totalBytes: allVideos.fold<int>(
          0,
          (sum, video) => sum + video.sizeBytes,
        ),
        updatedAt: newest.createdAt,
        cover: newest,
        isAll: true,
      ),
    );

    onProgress(
      GalleryScanProgress(
        stage: GalleryScanStage.done,
        label: 'Ready',
        completed: allVideos.length,
        total: allVideos.length,
        folderCount: folders.length,
        discoveredFolders: List<String>.unmodifiable(discovered),
      ),
    );

    return GalleryLoadResult(
      permission: permission.isLimited
          ? GalleryPermissionOutcome.limited
          : GalleryPermissionOutcome.granted,
      library: GalleryLibrary(
        folders: List.unmodifiable(folders),
        videos: List.unmodifiable(allVideos),
        scannedAt: DateTime.now(),
      ),
    );
  }

  GalleryVideo? _firstVideoOf(List<GalleryVideo> videos, String folderId) {
    for (final video in videos) {
      if (video.folderIds.contains(folderId)) return video;
    }
    return null;
  }

  GalleryVideo _mapAsset(AssetEntity asset, AssetPathEntity album) {
    final rawTitle = asset.title?.trim();
    final fileName = rawTitle == null || rawTitle.isEmpty
        ? 'VID_${asset.id.length > 8 ? asset.id.substring(asset.id.length - 8) : asset.id}.mp4'
        : rawTitle;
    final relativePath = asset.relativePath?.trim();
    final path = relativePath == null || relativePath.isEmpty
        ? album.name
        : relativePath;
    return GalleryVideo(
      id: asset.id,
      fileName: fileName,
      folderIds: List<String>.unmodifiable([album.id]),
      folderName: album.name,
      folderPath: path,
      createdAt: asset.createDateTime,
      duration: Duration(seconds: asset.duration),
      width: asset.orientatedWidth,
      height: asset.orientatedHeight,
      sizeBytes: _estimateBytes(asset),
      entity: asset,
    );
  }

  int _estimateBytes(AssetEntity asset) {
    // Rough estimate when the platform does not expose a file size:
    // 1 MB per second of 1080p is a good approximation for phone videos.
    final seconds = asset.duration <= 0 ? 1 : asset.duration;
    final pixels = asset.orientatedWidth * asset.orientatedHeight;
    final bytesPerSecond = pixels >= 3840 * 2160
        ? 8 * 1024 * 1024
        : pixels >= 1920 * 1080
        ? 2 * 1024 * 1024
        : 900 * 1024;
    return seconds * bytesPerSecond;
  }

  /// Demo library for desktop previews and widget tests.
  Future<GalleryLoadResult> _loadDemo(ScanProgressCallback onProgress) async {
    onProgress(
      const GalleryScanProgress(
        stage: GalleryScanStage.permission,
        label: 'Gallery access is only available on phones',
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 220));

    const demoDays = [
      (
        asset: 'assets/images/post_bigsur.png',
        name: 'BigSur_Coast_4K.mp4',
        day: 18,
        seconds: 24,
      ),
      (
        asset: 'assets/images/post_tokyo.png',
        name: 'Tokyo_Rain_Night.mp4',
        day: 14,
        seconds: 31,
      ),
      (
        asset: 'assets/images/folder_trips.png',
        name: 'Coast_Road_Drive.mp4',
        day: 9,
        seconds: 64,
      ),
      (
        asset: 'assets/images/folder_screen_rec.png',
        name: 'Studio_Waveform_Edit.mp4',
        day: 2,
        seconds: 52,
      ),
      (
        asset: 'assets/images/folder_camera.png',
        name: 'Morning_Swell_1080p.mp4',
        day: 25,
        seconds: 42,
      ),
      (
        asset: 'assets/images/folder_downloads.png',
        name: 'Gallery_Skylight.mp4',
        day: 5,
        seconds: 15,
      ),
    ];

    const albums = [
      (id: 'demo_camera', name: 'Camera', path: 'DCIM/Camera', assets: [0, 4]),
      (id: 'demo_trips', name: 'Trips', path: 'Movies/Trips', assets: [1, 2]),
      (
        id: 'demo_screen',
        name: 'Screen Recordings',
        path: 'DCIM/ScreenRec',
        assets: [3],
      ),
      (id: 'demo_downloads', name: 'Downloads', path: 'Download', assets: [5]),
    ];

    final discovered = <String>[];
    for (final album in albums) {
      discovered.add(album.name);
      onProgress(
        GalleryScanProgress(
          stage: GalleryScanStage.folders,
          label: 'Found ${discovered.length} folders',
          completed: discovered.length,
          total: albums.length,
          folderCount: discovered.length,
          discoveredFolders: List<String>.unmodifiable(discovered),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 180));
    }

    final videos = <String, GalleryVideo>{};
    final total = demoDays.length;
    for (var i = 0; i < demoDays.length; i++) {
      final entry = demoDays[i];
      final album = albums.firstWhere((album) => album.assets.contains(i));
      final createdAt = DateTime(2026, 11, entry.day, 9 + i, 24 + i);
      videos[entry.name] = GalleryVideo(
        id: entry.name,
        fileName: entry.name,
        folderIds: List<String>.unmodifiable([
          for (final album in albums)
            if (album.assets.contains(i)) album.id,
        ]),
        folderName: album.name,
        folderPath: album.path,
        createdAt: createdAt,
        duration: Duration(seconds: entry.seconds),
        width: i.isEven ? 2160 : 3840,
        height: i.isEven ? 3840 : 2160,
        sizeBytes: entry.seconds * 2 * 1024 * 1024,
        assetPath: entry.asset,
      );
      onProgress(
        GalleryScanProgress(
          stage: GalleryScanStage.videos,
          label: 'Scanning ${album.name}',
          completed: i + 1,
          total: total,
          folderCount: albums.length,
          discoveredFolders: List<String>.unmodifiable(discovered),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 140));
    }

    final allVideos = sortGalleryVideos(videos.values, newestFirst: true);
    final folders = <GalleryFolder>[
      GalleryFolder(
        id: 'all',
        name: 'All Videos',
        path: 'Device library',
        videoCount: allVideos.length,
        totalBytes: allVideos.fold<int>(
          0,
          (sum, video) => sum + video.sizeBytes,
        ),
        updatedAt: allVideos.first.createdAt,
        cover: allVideos.first,
        isAll: true,
      ),
      for (final album in albums)
        GalleryFolder(
          id: album.id,
          name: album.name,
          path: album.path,
          videoCount: album.assets.length,
          totalBytes: [
            for (final index in album.assets) videos[demoDays[index].name]!,
          ].fold<int>(0, (sum, video) => sum + video.sizeBytes),
          updatedAt: [
            for (final index in album.assets) videos[demoDays[index].name]!,
          ].first.createdAt,
          cover: [
            for (final index in album.assets) videos[demoDays[index].name]!,
          ].first,
        ),
    ];

    onProgress(
      GalleryScanProgress(
        stage: GalleryScanStage.done,
        label: 'Ready',
        completed: allVideos.length,
        total: allVideos.length,
        folderCount: folders.length,
        discoveredFolders: List<String>.unmodifiable(discovered),
      ),
    );

    return GalleryLoadResult(
      library: GalleryLibrary(
        folders: List.unmodifiable(folders),
        videos: List.unmodifiable(allVideos),
        scannedAt: DateTime.now(),
        isDemo: true,
      ),
    );
  }
}
