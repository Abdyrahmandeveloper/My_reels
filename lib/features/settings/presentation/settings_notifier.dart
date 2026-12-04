import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

  String get cacheLabel => cacheCleared
      ? '0.0 MB cached'
      : '${cacheMb.toStringAsFixed(1)} MB cached';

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
  @override
  SettingsState build() {
    return const SettingsState(
      startMuted: true,
      autoLoop: true,
      hideShortClips: false,
      autoScan: true,
      confirmDelete: true,
      feedOrder: FeedOrder.newest,
      cacheMb: 42.6,
      cacheCleared: false,
    );
  }

  void toggleStartMuted() {
    state = state.copyWith(startMuted: !state.startMuted);
  }

  void toggleAutoLoop() {
    state = state.copyWith(autoLoop: !state.autoLoop);
  }

  void toggleHideShortClips() {
    state = state.copyWith(hideShortClips: !state.hideShortClips);
  }

  void toggleAutoScan() {
    state = state.copyWith(autoScan: !state.autoScan);
  }

  void toggleConfirmDelete() {
    state = state.copyWith(confirmDelete: !state.confirmDelete);
  }

  void cycleFeedOrder() {
    const values = FeedOrder.values;
    final nextIndex = (state.feedOrder.index + 1) % values.length;
    state = state.copyWith(feedOrder: values[nextIndex]);
  }

  void clearCache() {
    state = state.copyWith(cacheMb: 0, cacheCleared: true);
  }

  void resetPreferences() {
    state = const SettingsState(
      startMuted: true,
      autoLoop: true,
      hideShortClips: false,
      autoScan: true,
      confirmDelete: true,
      feedOrder: FeedOrder.newest,
      cacheMb: 42.6,
      cacheCleared: false,
    );
  }
}

final settingsNotifierProvider =
    NotifierProvider<SettingsNotifier, SettingsState>(SettingsNotifier.new);
