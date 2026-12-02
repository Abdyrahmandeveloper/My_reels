import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppNavTab {
  home,
  search,
  folders,
  reels,
  saved,
}

final class AppNavTabNotifier extends Notifier<AppNavTab> {
  @override
  AppNavTab build() => AppNavTab.home;

  void selectTab(AppNavTab tab) {
    if (state == tab) return;
    state = tab;
  }
}

final appNavTabProvider =
    NotifierProvider<AppNavTabNotifier, AppNavTab>(AppNavTabNotifier.new);
