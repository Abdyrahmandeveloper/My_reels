import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

@immutable
class LibraryPrefsState {
  const LibraryPrefsState({this.hiddenFolderIds = const {}});

  final Set<String> hiddenFolderIds;

  bool isVisible(String folderId) => !hiddenFolderIds.contains(folderId);

  LibraryPrefsState copyWith({Set<String>? hiddenFolderIds}) {
    return LibraryPrefsState(
      hiddenFolderIds: hiddenFolderIds ?? this.hiddenFolderIds,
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

  void showAll() {
    if (state.hiddenFolderIds.isEmpty) return;
    state = state.copyWith(hiddenFolderIds: const {});
  }
}

final libraryPrefsProvider =
    NotifierProvider<LibraryPrefsNotifier, LibraryPrefsState>(
      LibraryPrefsNotifier.new,
    );
