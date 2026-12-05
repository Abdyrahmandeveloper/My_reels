import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/storage/local_store.dart';

@immutable
class LibraryPrefsState {
  const LibraryPrefsState({this.hiddenFolderIds = const {}, this.feedFolderIds});

  final Set<String> hiddenFolderIds;

  /// Folders the user picked for the feed. Null means every visible folder.
  final Set<String>? feedFolderIds;

  bool isVisible(String folderId) => !hiddenFolderIds.contains(folderId);

  bool get hasFeedFolderFilter => feedFolderIds != null;

  bool isInFeed(String folderId) =>
      feedFolderIds == null || feedFolderIds!.contains(folderId);

  static const Object _unset = Object();

  LibraryPrefsState copyWith({
    Set<String>? hiddenFolderIds,
    Object? feedFolderIds = _unset,
  }) {
    return LibraryPrefsState(
      hiddenFolderIds: hiddenFolderIds ?? this.hiddenFolderIds,
      feedFolderIds: identical(feedFolderIds, _unset)
          ? this.feedFolderIds
          : feedFolderIds as Set<String>?,
    );
  }
}

final class LibraryPrefsNotifier extends Notifier<LibraryPrefsState> {
  static const String _hiddenKey = 'prefs.hiddenFolders';
  static const String _feedKey = 'prefs.feedFolders';
  static const String _feedSetKey = 'prefs.feedFoldersSet';

  @override
  LibraryPrefsState build() {
    final store = LocalStore.instance;
    final hasFeedFilter = store.readBool(_feedSetKey);
    return LibraryPrefsState(
      hiddenFolderIds: store.readStringSet(_hiddenKey),
      feedFolderIds: hasFeedFilter
          ? store.readStringSet(_feedKey)
          : null,
    );
  }

  void _persist() {
    final store = LocalStore.instance;
    store.write(_hiddenKey, state.hiddenFolderIds.toList());
    store.write(_feedSetKey, state.feedFolderIds != null);
    store.write(_feedKey, state.feedFolderIds?.toList());
  }

  void toggleFolder(String folderId) {
    final hidden = {...state.hiddenFolderIds};
    if (!hidden.remove(folderId)) hidden.add(folderId);
    state = state.copyWith(hiddenFolderIds: hidden);
    _persist();
  }

  /// Empty selection means "all folders". Tapping a folder while all folders
  /// are selected starts a custom selection with just that folder.
  void toggleFeedFolder(String folderId) {
    final current = state.feedFolderIds;
    if (current == null) {
      state = state.copyWith(feedFolderIds: {folderId});
      _persist();
      return;
    }
    final selected = {...current};
    if (!selected.remove(folderId)) selected.add(folderId);
    state = state.copyWith(feedFolderIds: selected);
    _persist();
  }

  void showAllFeedFolders() {
    if (state.feedFolderIds == null) return;
    state = state.copyWith(feedFolderIds: null);
    _persist();
  }

  void showAll() {
    if (state.hiddenFolderIds.isEmpty) return;
    state = state.copyWith(hiddenFolderIds: const {});
    _persist();
  }

  void resetAll() {
    if (state.hiddenFolderIds.isEmpty && state.feedFolderIds == null) return;
    state = state.copyWith(hiddenFolderIds: const {}, feedFolderIds: null);
    _persist();
  }
}

final libraryPrefsProvider =
    NotifierProvider<LibraryPrefsNotifier, LibraryPrefsState>(
      LibraryPrefsNotifier.new,
    );
