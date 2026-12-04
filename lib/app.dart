import 'package:flutter/material.dart';
import 'package:my_reels/features/library/presentation/gallery_loading_screen.dart';
import 'package:my_reels/theme/app_theme.dart';

class MyReelsApp extends StatelessWidget {
  const MyReelsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My Reels',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: const GalleryLoadingScreen(),
    );
  }
}
