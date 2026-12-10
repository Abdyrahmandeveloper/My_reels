import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/storage/local_store.dart';
import 'package:my_reels/features/library/presentation/video_preload_cache.dart';

enum FeedOrder {
  shuffle('Shuffle'),
  newest('Newest First'),
  oldest('Oldest First');

  const FeedOrder(this.label);
  final String label;
}

@immutable
class SettingsState {
  const SettingsState({
    required this.startMuted,
    required this.autoLoop,
    required this.hideShortClips,
    required this.autoScan,
    required this.confirmDelete,
    required this.feedOrder,
    required this.snapSpeed,
    required this.cacheMb,
    required this.cacheCleared,
  });

  final bool startMuted;
  final bool autoLoop;
  final bool hideShortClips;
  final bool autoScan;
  final bool confirmDelete;
  final FeedOrder feedOrder;

  /// How fast the next reel lands after the finger lifts, as a factor of the
  /// tuned default: 0.5 is the slowest, 1.5 the fastest, 1.0 the default.
  final double snapSpeed;

  final double cacheMb;
  final bool cacheCleared;

  /// The memory the decoded thumbnails take right now. This is RAM only: no
  /// video or photo on the device is touched by the clear button.
  String get cacheLabel => '${cacheMb.toStringAsFixed(1)} MB of thumbnails in memory';

  SettingsState copyWith({
    bool? startMuted,
    bool? autoLoop,
    bool? hideShortClips,
    bool? autoScan,
    bool? confirmDelete,
    FeedOrder? feedOrder,
    double? snapSpeed,
    double? cacheMb,
    bool? cacheCleared,
  }) {
    return SettingsState(
      startMuted: startMuted ?? this.startMuted,
      autoLoop: autoLoop ?? this.autoLoop,
      hideShortClips: hideShortClips ?? this.hideShortClips,
      autoScan: autoScan ?? this.autoScan,
      confirmDelete: confirmDelete ?? this.confirmDelete,
      feedOrder: feedOrder ?? this.feedOrder,
      snapSpeed: snapSpeed ?? this.snapSpeed,
      cacheMb: cacheMb ?? this.cacheMb,
      cacheCleared: cacheCleared ?? this.cacheCleared,
    );
  }
}

final class SettingsNotifier extends Notifier<SettingsState> {
  static const String _startMutedKey = 'settings.startMuted';
  static const String _autoLoopKey = 'settings.autoLoop';
  static const String _hideShortKey = 'settings.hideShortClips';
  static const String _autoScanKey = 'settings.autoScan';
  static const String _confirmDeleteKey = 'settings.confirmDelete';
  static const String _feedOrderKey = 'settings.feedOrder';
  static const String _snapSpeedKey = 'settings.snapSpeed';

  /// Bounds of the swipe speed slider. 0.4 lands a clip in about a quarter of
  /// a second, 2.0 in about a twentieth, so the ends of the slider are easy to
  /// tell apart.
  static const double minSnapSpeed = 0.4;
  static const double maxSnapSpeed = 2.0;
  static const double defaultSnapSpeed = 1.0;

  /// Steps between the two ends of the slider.
  static const int snapSpeedSteps = 32;

  static const SettingsState _defaults = SettingsState(
    startMuted: true,
    autoLoop: true,
    hideShortClips: false,
    autoScan: true,
    confirmDelete: true,
    feedOrder: FeedOrder.newest,
    snapSpeed: defaultSnapSpeed,
    cacheMb: 0,
    cacheCleared: false,
  );

  bool _disposed = false;

  @override
  SettingsState build() {
    ref.onDispose(() => _disposed = true);
    final store = LocalStore.instance;
    final orderName = store.readString(_feedOrderKey);
    return SettingsState(
      startMuted: store.readBool(_startMutedKey, fallback: _defaults.startMuted),
      autoLoop: store.readBool(_autoLoopKey, fallback: _defaults.autoLoop),
      hideShortClips: store.readBool(
        _hideShortKey,
        fallback: _defaults.hideShortClips,
      ),
      autoScan: store.readBool(_autoScanKey, fallback: _defaults.autoScan),
      confirmDelete: store.readBool(
        _confirmDeleteKey,
        fallback: _defaults.confirmDelete,
      ),
      feedOrder: FeedOrder.values.firstWhere(
        (order) => order.name == orderName,
        orElse: () => _defaults.feedOrder,
      ),
      snapSpeed: store
          .readDouble(_snapSpeedKey, fallback: defaultSnapSpeed)
          .clamp(minSnapSpeed, maxSnapSpeed),
      cacheMb: _currentCacheMb(),
      cacheCleared: false,
    );
  }

  /// Size of the decoded thumbnail cache `Flutter` is holding in memory, in MB.
  static double _currentCacheMb() =>
      PaintingBinding.instance.imageCache.currentSizeBytes / (1024 * 1024);

  void _persist() {
    final store = LocalStore.instance;
    store.write(_startMutedKey, state.startMuted);
    store.write(_autoLoopKey, state.autoLoop);
    store.write(_hideShortKey, state.hideShortClips);
    store.write(_autoScanKey, state.autoScan);
    store.write(_confirmDeleteKey, state.confirmDelete);
    store.write(_feedOrderKey, state.feedOrder.name);
    store.write(_snapSpeedKey, state.snapSpeed);
  }

  void toggleStartMuted() {
    state = state.copyWith(startMuted: !state.startMuted);
    _persist();
  }

  void toggleAutoLoop() {
    state = state.copyWith(autoLoop: !state.autoLoop);
    _persist();
  }

  void toggleHideShortClips() {
    state = state.copyWith(hideShortClips: !state.hideShortClips);
    _persist();
  }

  void toggleAutoScan() {
    state = state.copyWith(autoScan: !state.autoScan);
    _persist();
  }

  void toggleConfirmDelete() {
    state = state.copyWith(confirmDelete: !state.confirmDelete);
    _persist();
  }

  void cycleFeedOrder() {
    const values = FeedOrder.values;
    final nextIndex = (state.feedOrder.index + 1) % values.length;
    state = state.copyWith(feedOrder: values[nextIndex]);
    _persist();
  }

  /// [persist] is false while the finger is still on the slider, so a drag
  /// does not write the device store on every frame.
  void setSnapSpeed(double value, {bool persist = true}) {
    final next = value.clamp(minSnapSpeed, maxSnapSpeed).toDouble();
    if (next != state.snapSpeed) state = state.copyWith(snapSpeed: next);
    if (persist) LocalStore.instance.write(_snapSpeedKey, state.snapSpeed);
  }

  /// Re-reads the real cache size (cheap) so the row reflects what is actually
  /// held right now instead of a stored number.
  void refreshCacheSize() {
    if (_disposed) return;
    state = state.copyWith(
      cacheMb: _currentCacheMb(),
      cacheCleared: false,
    );
  }

  /// Drops the decoded thumbnails and the warm Reels players, then reports the
  /// size that is really left.
  Future<void> clearCache() async {
    final imageCache = PaintingBinding.instance.imageCache;
    imageCache.clear();
    imageCache.clearLiveImages();
    await VideoPreloadCache.instance.clear();
    if (_disposed) return;
    state = state.copyWith(
      cacheMb: _currentCacheMb(),
      cacheCleared: true,
    );
  }

  void resetPreferences() {
    // The cache row describes live memory, not a preference, so resetting
    // preferences must not bring back an old (or invented) size.
    state = _defaults.copyWith(
      cacheMb: state.cacheMb,
      cacheCleared: state.cacheCleared,
    );
    _persist();
  }
}

final settingsNotifierProvider =
    NotifierProvider<SettingsNotifier, SettingsState>(SettingsNotifier.new);
