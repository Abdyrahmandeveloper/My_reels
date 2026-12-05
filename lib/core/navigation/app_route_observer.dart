import 'package:flutter/material.dart';

/// Lets full-screen routes (folder profile, stories, landscape player) tell
/// the screens underneath to pause their video playback.
///
/// Only [PageRoute]s are tracked: dialogs and bottom sheets are popup routes,
/// so opening the three-dot sheet or the tag sheet keeps the reel playing
/// behind them.
final RouteObserver<PageRoute<dynamic>> appRouteObserver =
    RouteObserver<PageRoute<dynamic>>();
