import 'package:flutter/material.dart';
import 'package:my_reels/core/playback/playback_coordinator.dart';

/// Lets full-screen routes (folder profile, stories, landscape player) tell
/// the screens underneath to pause their video playback.
///
/// Only [PageRoute]s are tracked: dialogs and bottom sheets are popup routes,
/// so opening the three-dot sheet or the tag sheet keeps the reel playing
/// behind them.
class AppRouteObserver extends RouteObserver<PageRoute<dynamic>> {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    // A full-screen page covers the player that opened it. Pause it right away
    // instead of waiting for each screen's RouteAware callback, so no audio
    // ever leaks from under a pushed route.
    if (route is PageRoute) PlaybackCoordinator.instance.pauseAll();
  }
}

final RouteObserver<PageRoute<dynamic>> appRouteObserver = AppRouteObserver();
