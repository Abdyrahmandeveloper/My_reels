import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/features/folders/domain/folders_models.dart';
import 'package:my_reels/features/folders/presentation/folders_notifier.dart';
import 'package:my_reels/features/folders/presentation/widgets/folder_profile_view.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

/// Full-screen folder profile route. Pushing it keeps the tab that opened it
/// underneath, so both the in-app back button and Android back return there.
class FolderProfileScreen extends StatelessWidget {
  const FolderProfileScreen({super.key, required this.folder});

  final FolderAlbum folder;

  static Future<void> open(BuildContext context, FolderAlbum folder) {
    return Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 190),
        reverseTransitionDuration: const Duration(milliseconds: 150),
        pageBuilder: (context, animation, secondaryAnimation) =>
            FolderProfileScreen(folder: folder),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.04, 0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  static bool openByName(
    BuildContext context,
    WidgetRef ref,
    String folderName,
  ) {
    final normalized = folderName.trim().toLowerCase();
    final folders = ref.read(foldersNotifierProvider).folders;
    FolderAlbum? match;
    for (final folder in folders) {
      if (folder.name.trim().toLowerCase() == normalized) {
        match = folder;
        break;
      }
    }
    match ??= folders
        .where(
          (folder) =>
              folder.name.toLowerCase().contains(normalized) ||
              normalized.contains(folder.name.toLowerCase()),
        )
        .firstOrNull;
    if (match == null) return false;
    open(context, match);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Scaffold(
      backgroundColor: tokens.surface,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: ReelVaultTokens.shellMaxWidth,
            ),
            child: FolderProfileView(folder: folder),
          ),
        ),
      ),
    );
  }
}
