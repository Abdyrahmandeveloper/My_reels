import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/storage/local_store.dart';

/// Which clips were already played and when. Kept separate from
/// [InteractionsState] so playing a clip never rebuilds the whole feed.
@immutable
class WatchHistoryState {
  const WatchHistoryState({
    this.lastWatched = const <String, DateTime>{},
    this.playCounts = const <String, int>{},
  });

  final Map<String, DateTime> lastWatched;
  final Map<String, int> playCounts;

  DateTime? watchedAt(String videoId) => lastWatched[videoId];

  bool hasWatched(String videoId) => lastWatched.containsKey(videoId);

  int playCount(String videoId) => playCounts[videoId] ?? 0;
}

final class WatchHistoryNotifier extends Notifier<WatchHistoryState> {
  static const String _lastKey = 'watch.last';
  static const String _countKey = 'watch.counts';

  @override
  WatchHistoryState build() {
    final store = LocalStore.instance;
    return WatchHistoryState(
      lastWatched: {
        for (final entry in store.readIntMap(_lastKey).entries)
          entry.key: DateTime.fromMillisecondsSinceEpoch(entry.value),
      },
      playCounts: store.readIntMap(_countKey),
    );
  }

  /// Records one view per clip activation, not one per frame.
  void markWatched(String videoId, {DateTime? at}) {
    final now = at ?? DateTime.now();
    final previous = state.lastWatched[videoId];
    if (previous != null &&
        now.difference(previous) < const Duration(seconds: 2)) {
      return;
    }
    final lastWatched = <String, DateTime>{...state.lastWatched, videoId: now};
    final playCounts = <String, int>{
      ...state.playCounts,
      videoId: state.playCount(videoId) + 1,
    };
    state = WatchHistoryState(
      lastWatched: lastWatched,
      playCounts: playCounts,
    );
    final store = LocalStore.instance;
    store.write(_lastKey, {
      for (final entry in lastWatched.entries)
        entry.key: entry.value.millisecondsSinceEpoch,
    });
    store.write(_countKey, playCounts);
  }

  void clear() {
    state = const WatchHistoryState();
    final store = LocalStore.instance;
    store.write(_lastKey, null);
    store.write(_countKey, null);
  }
}

final watchHistoryProvider =
    NotifierProvider<WatchHistoryNotifier, WatchHistoryState>(
      WatchHistoryNotifier.new,
    );
