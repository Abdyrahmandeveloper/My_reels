import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/storage/local_store.dart';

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
    required this.cacheMb,
    required this.cacheCleared,
  });

  final bool startMuted;
  final bool autoLoop;
  final bool hideShortClips;
  final bool autoScan;
  final bool confirmDelete;
  final FeedOrder feedOrder;
  final double cacheMb;
  final bool cacheCleared;

  String get cacheLabel =>
      cacheCleared ? '0.0 MB cached' : '${cacheMb.toStringAsFixed(1)} MB cached';

  SettingsState copyWith({
    bool? startMuted,
    bool? autoLoop,
    bool? hideShortClips,
    bool? autoScan,
    bool? confirmDelete,
    FeedOrder? feedOrder,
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

  static const SettingsState _defaults = SettingsState(
    startMuted: true,
    autoLoop: true,
    hideShortClips: false,
    autoScan: true,
    confirmDelete: true,
    feedOrder: FeedOrder.newest,
    cacheMb: 42.6,
    cacheCleared: false,
  );

  @override
  SettingsState build() {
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
      cacheMb: _defaults.cacheMb,
      cacheCleared: false,
    );
  }

  void _persist() {
    final store = LocalStore.instance;
    store.write(_startMutedKey, state.startMuted);
    store.write(_autoLoopKey, state.autoLoop);
    store.write(_hideShortKey, state.hideShortClips);
    store.write(_autoScanKey, state.autoScan);
    store.write(_confirmDeleteKey, state.confirmDelete);
    store.write(_feedOrderKey, state.feedOrder.name);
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

  void clearCache() {
    state = state.copyWith(cacheMb: 0, cacheCleared: true);
  }

  void resetPreferences() {
    state = _defaults;
    _persist();
  }
}

final settingsNotifierProvider =
    NotifierProvider<SettingsNotifier, SettingsState>(SettingsNotifier.new);
