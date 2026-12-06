import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/storage/local_store.dart';

enum InteractionKind { liked, saved, tagged }

@immutable
class InteractionEvent {
  const InteractionEvent({
    required this.videoId,
    required this.kind,
    required this.at,
    this.tag,
  });

  final String videoId;
  final InteractionKind kind;
  final DateTime at;
  final String? tag;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is InteractionEvent &&
            other.videoId == videoId &&
            other.kind == kind &&
            other.at == at &&
            other.tag == tag);
  }

  @override
  int get hashCode => Object.hash(videoId, kind, at, tag);
}

@immutable
class InteractionsState {
  const InteractionsState({
    this.likedIds = const {},
    this.savedIds = const {},
    this.mutedIds = const {},
    this.hiddenIds = const {},
    this.renamed = const {},
    this.tags = const {},
    this.events = const [],
  });

  final Set<String> likedIds;
  final Set<String> savedIds;
  final Set<String> mutedIds;

  /// Clips removed from the in-app feed (the device file is untouched).
  final Set<String> hiddenIds;
  final Map<String, String> renamed;
  final Map<String, List<String>> tags;
  final List<InteractionEvent> events;

  bool isLiked(String videoId) => likedIds.contains(videoId);
  bool isSaved(String videoId) => savedIds.contains(videoId);
  bool isMuted(String videoId) => mutedIds.contains(videoId);
  bool isHidden(String videoId) => hiddenIds.contains(videoId);

  String displayName(String videoId, String fallback) =>
      renamed[videoId] ?? fallback;

  List<String> tagsFor(String videoId) => tags[videoId] ?? const [];

  InteractionsState copyWith({
    Set<String>? likedIds,
    Set<String>? savedIds,
    Set<String>? mutedIds,
    Set<String>? hiddenIds,
    Map<String, String>? renamed,
    Map<String, List<String>>? tags,
    List<InteractionEvent>? events,
  }) {
    return InteractionsState(
      likedIds: likedIds ?? this.likedIds,
      savedIds: savedIds ?? this.savedIds,
      mutedIds: mutedIds ?? this.mutedIds,
      hiddenIds: hiddenIds ?? this.hiddenIds,
      renamed: renamed ?? this.renamed,
      tags: tags ?? this.tags,
      events: events ?? this.events,
    );
  }
}

final class InteractionsNotifier extends Notifier<InteractionsState> {
  static const String _likedKey = 'interactions.liked';
  static const String _savedKey = 'interactions.saved';
  static const String _mutedKey = 'interactions.muted';
  static const String _hiddenKey = 'interactions.hidden';
  static const String _renamedKey = 'interactions.renamed';
  static const String _tagsKey = 'interactions.tags';
  static const String _eventsKey = 'interactions.events';

  /// The activity feed is a history, so it is capped instead of growing with
  /// the library forever. Newest events are kept.
  static const int _maxEvents = 500;

  @override
  InteractionsState build() {
    final store = LocalStore.instance;
    return InteractionsState(
      likedIds: store.readStringSet(_likedKey),
      savedIds: store.readStringSet(_savedKey),
      mutedIds: store.readStringSet(_mutedKey),
      hiddenIds: store.readStringSet(_hiddenKey),
      renamed: store.readStringMap(_renamedKey),
      tags: store.readStringListMap(_tagsKey),
      events: _readEvents(store),
    );
  }

  /// Activity used to live only in memory, so every app start showed an empty
  /// "No activity yet" screen. It is now stored next to likes and saves.
  static List<InteractionEvent> _readEvents(LocalStore store) {
    final raw = store.read(_eventsKey);
    if (raw is! List) return const [];
    final events = <InteractionEvent>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final videoId = item['videoId'];
      final kindName = item['kind'];
      final atMs = item['at'];
      if (videoId is! String || kindName is! String || atMs is! num) continue;
      InteractionKind? kind;
      for (final candidate in InteractionKind.values) {
        if (candidate.name == kindName) {
          kind = candidate;
          break;
        }
      }
      if (kind == null) continue;
      final tag = item['tag'];
      events.add(
        InteractionEvent(
          videoId: videoId,
          kind: kind,
          at: DateTime.fromMillisecondsSinceEpoch(atMs.toInt()),
          tag: tag is String ? tag : null,
        ),
      );
    }
    return events;
  }

  void _persist() {
    final store = LocalStore.instance;
    store.write(_likedKey, state.likedIds.toList());
    store.write(_savedKey, state.savedIds.toList());
    store.write(_mutedKey, state.mutedIds.toList());
    store.write(_hiddenKey, state.hiddenIds.toList());
    store.write(_renamedKey, state.renamed);
    store.write(_tagsKey, state.tags);
    store.write(_eventsKey, [
      for (final event in state.events.take(_maxEvents))
        {
          'videoId': event.videoId,
          'kind': event.kind.name,
          'at': event.at.millisecondsSinceEpoch,
          if (event.tag != null) 'tag': event.tag,
        },
    ]);
  }

  void toggleLike(String videoId) {
    final liked = {...state.likedIds};
    final events = [...state.events];
    if (liked.remove(videoId)) {
      events.removeWhere(
        (event) =>
            event.videoId == videoId && event.kind == InteractionKind.liked,
      );
    } else {
      liked.add(videoId);
      events.insert(
        0,
        InteractionEvent(
          videoId: videoId,
          kind: InteractionKind.liked,
          at: DateTime.now(),
        ),
      );
    }
    state = state.copyWith(likedIds: liked, events: events);
    _persist();
  }

  /// Used by the double-tap gesture: double-tapping must always like the
  /// clip, never unlike it.
  void setLiked(String videoId, bool liked) {
    if (state.isLiked(videoId) == liked) return;
    toggleLike(videoId);
  }

  void toggleSave(String videoId) {
    final saved = {...state.savedIds};
    final events = [...state.events];
    if (saved.remove(videoId)) {
      events.removeWhere(
        (event) =>
            event.videoId == videoId && event.kind == InteractionKind.saved,
      );
    } else {
      saved.add(videoId);
      events.insert(
        0,
        InteractionEvent(
          videoId: videoId,
          kind: InteractionKind.saved,
          at: DateTime.now(),
        ),
      );
    }
    state = state.copyWith(savedIds: saved, events: events);
    _persist();
  }

  void setSaved(String videoId, bool saved) {
    if (state.savedIds.contains(videoId) == saved) return;
    toggleSave(videoId);
  }

  void toggleMute(String videoId) {
    final muted = {...state.mutedIds};
    if (!muted.remove(videoId)) muted.add(videoId);
    state = state.copyWith(mutedIds: muted);
    _persist();
  }

  void rename(String videoId, String fileName) {
    state = state.copyWith(renamed: {...state.renamed, videoId: fileName});
    _persist();
  }

  void updateTags(String videoId, List<String> newTags) {
    final previous = state.tags[videoId] ?? const <String>[];
    final added = [
      for (final tag in newTags)
        if (!previous.contains(tag)) tag,
    ];
    final events = [...state.events];
    for (final tag in added) {
      events.insert(
        0,
        InteractionEvent(
          videoId: videoId,
          kind: InteractionKind.tagged,
          at: DateTime.now(),
          tag: tag,
        ),
      );
    }
    state = state.copyWith(
      tags: {...state.tags, videoId: List.unmodifiable(newTags)},
      events: events,
    );
    _persist();
  }

  void hide(String videoId) {
    state = state.copyWith(hiddenIds: {...state.hiddenIds, videoId});
    _persist();
  }

  void restoreAll() {
    state = const InteractionsState();
    _persist();
  }
}

final interactionsProvider =
    NotifierProvider<InteractionsNotifier, InteractionsState>(
      InteractionsNotifier.new,
    );
