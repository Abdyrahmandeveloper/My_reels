import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppNavTab { home, search, folders, reels, saved }

final class AppNavTabNotifier extends Notifier<AppNavTab> {
  final List<AppNavTab> _history = <AppNavTab>[];

  @override
  AppNavTab build() => AppNavTab.reels;

  bool get canGoBack => _history.isNotEmpty;

  void selectTab(AppNavTab tab) {
    if (state == tab) return;
    _history.add(state);
    if (_history.length > 12) _history.removeAt(0);
    state = tab;
  }

  /// Returns to the tab the user came from before the current one.
  bool goBack() {
    while (_history.isNotEmpty) {
      final previous = _history.removeLast();
      if (previous == state) continue;
      state = previous;
      return true;
    }
    return false;
  }

  void resetToReels() {
    _history.clear();
    if (state == AppNavTab.reels) return;
    state = AppNavTab.reels;
  }
}

final appNavTabProvider = NotifierProvider<AppNavTabNotifier, AppNavTab>(
  AppNavTabNotifier.new,
);
