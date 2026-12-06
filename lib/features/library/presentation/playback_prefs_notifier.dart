import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/storage/local_store.dart';

/// Speeds offered by the reel options sheet, slowest to fastest.
const List<double> kPlaybackSpeeds = <double>[0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

String formatPlaybackSpeed(double speed) {
  final text = speed == speed.roundToDouble()
      ? speed.toStringAsFixed(1)
      : speed.toString();
  return '${text}x';
}

/// Playback speed and loop choice for the clip that is playing right now.
///
/// These used to live inside the options sheet, so picking a speed only
/// changed a label while the video kept going at 1x. Keeping them in a
/// notifier lets the reel page apply the change to the live controller the
/// moment the sheet is tapped, and keeps the choice across swipes and app
/// restarts.
@immutable
class PlaybackPrefsState {
  const PlaybackPrefsState({this.speed = 1.0, this.loop = true});

  final double speed;
  final bool loop;

  String get speedLabel => formatPlaybackSpeed(speed);

  PlaybackPrefsState copyWith({double? speed, bool? loop}) {
    return PlaybackPrefsState(
      speed: speed ?? this.speed,
      loop: loop ?? this.loop,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is PlaybackPrefsState &&
            other.speed == speed &&
            other.loop == loop);
  }

  @override
  int get hashCode => Object.hash(speed, loop);
}

final class PlaybackPrefsNotifier extends Notifier<PlaybackPrefsState> {
  static const String _speedKey = 'playback.speed';
  static const String _loopKey = 'playback.loop';

  @override
  PlaybackPrefsState build() {
    final store = LocalStore.instance;
    final storedSpeed = store.readDouble(_speedKey, fallback: 1.0);
    return PlaybackPrefsState(
      speed: kPlaybackSpeeds.contains(storedSpeed) ? storedSpeed : 1.0,
      loop: store.readBool(_loopKey, fallback: true),
    );
  }

  void setSpeed(double speed) {
    if (state.speed == speed) return;
    state = state.copyWith(speed: speed);
    LocalStore.instance.write(_speedKey, speed);
  }

  /// Steps to the next speed, so the sheet stays a single tap.
  void cycleSpeed() {
    final index = kPlaybackSpeeds.indexOf(state.speed);
    final next = index < 0 ? 2 : (index + 1) % kPlaybackSpeeds.length;
    setSpeed(kPlaybackSpeeds[next]);
  }

  void setLoop(bool loop) {
    if (state.loop == loop) return;
    state = state.copyWith(loop: loop);
    LocalStore.instance.write(_loopKey, loop);
  }

  void toggleLoop() => setLoop(!state.loop);
}

final playbackPrefsProvider =
    NotifierProvider<PlaybackPrefsNotifier, PlaybackPrefsState>(
      PlaybackPrefsNotifier.new,
    );
