import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/features/library/presentation/interactions_notifier.dart';
import 'package:my_reels/features/library/presentation/library_notifier.dart';
import 'package:my_reels/features/library/presentation/library_prefs_notifier.dart';
import 'package:my_reels/features/library/presentation/watch_history_notifier.dart';
import 'package:my_reels/features/smart_collections/domain/smart_collection.dart';

final smartCollectionCountsProvider = Provider<Map<SmartCollection, int>>((
  ref,
) {
  final library = ref.watch(libraryProvider.select((state) => state.library));
  final interactions = ref.watch(interactionsProvider);
  final prefs = ref.watch(libraryPrefsProvider);
  final history = ref.watch(watchHistoryProvider);

  return {
    for (final collection in SmartCollection.values)
      collection: library == null
          ? 0
          : library.videos.where((video) {
              if (interactions.isHidden(video.id)) return false;
              if (!video.folderIds.any(prefs.isVisible)) return false;
              return collection.matches(
                video,
                lastWatched: history.lastWatched,
              );
            }).length,
  };
});
