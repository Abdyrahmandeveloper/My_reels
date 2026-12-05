import 'package:flutter/material.dart';

/// Lets full-screen routes (folder profile, stories, landscape player) tell
/// the screens underneath to pause their video playback.
final RouteObserver<ModalRoute<dynamic>> appRouteObserver =
    RouteObserver<ModalRoute<dynamic>>();
