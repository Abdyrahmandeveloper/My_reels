import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

@immutable
class LibraryPrefsState {
  const LibraryPrefsState({
    this.hiddenFolderIds = const {},
    this.feedFolderIds,
  });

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
  @override
  LibraryPrefsState build() => const LibraryPrefsState();

  void toggleFolder(String folderId) {
    final hidden = {...state.hiddenFolderIds};
    if (!hidden.remove(folderId)) hidden.add(folderId);
    state = state.copyWith(hiddenFolderIds: hidden);
  }

  /// Empty selection means "all folders". Tapping a folder while all folders
  /// are selected starts a custom selection with just that folder.
  void toggleFeedFolder(String folderId) {
    final current = state.feedFolderIds;
    if (current == null) {
      state = state.copyWith(feedFolderIds: {folderId});
      return;
    }
    final selected = {...current};
    if (!selected.remove(folderId)) selected.add(folderId);
    state = state.copyWith(feedFolderIds: selected);
  }

  void showAllFeedFolders() {
    if (state.feedFolderIds == null) return;
    state = state.copyWith(feedFolderIds: null);
  }

  void showAll() {
    if (state.hiddenFolderIds.isEmpty) return;
    state = state.copyWith(hiddenFolderIds: const {});
  }

  void resetAll() {
    if (state.hiddenFolderIds.isEmpty && state.feedFolderIds == null) return;
    state = state.copyWith(hiddenFolderIds: const {}, feedFolderIds: null);
  }
}

final libraryPrefsProvider =
    NotifierProvider<LibraryPrefsNotifier, LibraryPrefsState>(
      LibraryPrefsNotifier.new,
    );
