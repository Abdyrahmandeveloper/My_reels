import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/storage/local_store.dart';

/// The last queries the user searched for, newest first, persisted so they
/// survive an app restart. Used by the Search tab to show "Recent searches".
final class RecentSearchesNotifier extends Notifier<List<String>> {
  static const String _key = 'search.recent';
  static const int _limit = 8;

  @override
  List<String> build() => LocalStore.instance.readStringList(_key);

  /// "sunset" and "#sunset" are the same search; the newest spelling wins.
  String _normalize(String value) {
    var clean = value.trim().toLowerCase();
    while (clean.startsWith('#')) {
      clean = clean.substring(1);
    }
    return clean;
  }

  void record(String query) {
    final clean = query.trim();
    if (clean.isEmpty) return;
    final normalized = _normalize(clean);
    final next = <String>[
      clean,
      for (final item in state)
        if (_normalize(item) != normalized) item,
    ];
    state = List.unmodifiable(next.take(_limit));
    LocalStore.instance.write(_key, state);
  }

  void remove(String query) {
    final normalized = _normalize(query);
    final next = [
      for (final item in state)
        if (_normalize(item) != normalized) item,
    ];
    if (next.length == state.length) return;
    state = List.unmodifiable(next);
    LocalStore.instance.write(_key, state);
  }

  void clear() {
    if (state.isEmpty) return;
    state = const [];
    LocalStore.instance.write(_key, null);
  }
}

final recentSearchesProvider =
    NotifierProvider<RecentSearchesNotifier, List<String>>(
      RecentSearchesNotifier.new,
    );
