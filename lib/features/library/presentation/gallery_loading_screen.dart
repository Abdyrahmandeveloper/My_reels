import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/app_shell.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/library_notifier.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

/// First-run experience: asks for gallery access and shows every scan step
/// (permission, folder discovery, per-album video scan) as it happens.
class GalleryLoadingScreen extends ConsumerStatefulWidget {
  const GalleryLoadingScreen({super.key});

  @override
  ConsumerState<GalleryLoadingScreen> createState() =>
      _GalleryLoadingScreenState();
}

class _GalleryLoadingScreenState extends ConsumerState<GalleryLoadingScreen> {
  bool _started = false;
  bool _navigating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  void _start({bool force = false}) {
    if (_started && !force) return;
    _started = true;
    ref.read(libraryProvider.notifier).load(force: force);
  }

  Future<void> _openApp() async {
    if (_navigating || !mounted) return;
    _navigating = true;
    await _warmThumbnails();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const AppShell(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  /// The scan is the right place to pay the heavy cost: warm folder covers and
  /// the first feed thumbnails so Home / Search / Folders open without a hitch.
  Future<void> _warmThumbnails() async {
    final library = ref.read(libraryProvider).library;
    if (library == null) return;

    final warmups = <Future<void>>[
      for (final folder in library.folders.take(10))
        if (folder.cover != null)
          precacheImage(
            mediaImageProvider(folder.cover!.thumbnail, decodeSize: 512),
            context,
          ).catchError((Object _) {}),
      for (final video in library.videos.take(12))
        precacheImage(
          mediaImageProvider(video.thumbnail, decodeSize: 900),
          context,
        ).catchError((Object _) {}),
    ];
    if (warmups.isEmpty) return;
    try {
      await Future.wait(warmups).timeout(const Duration(milliseconds: 1200));
    } catch (_) {
      // Thumbnail warmup is an optimization, never a reason to block startup.
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final state = ref.watch(libraryProvider);

    ref.listen<LibraryState>(libraryProvider, (previous, next) {
      if (!next.isReady || previous?.isReady == true) return;
      Future<void>.delayed(const Duration(milliseconds: 420), _openApp);
    });

    if (state.isReady) {
      Future<void>.delayed(const Duration(milliseconds: 420), _openApp);
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Color(0xFF0B0D10),
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: tokens.surface,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: ReelVaultTokens.shellMaxWidth,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: ReelVaultTokens.gutterXl,
                  vertical: ReelVaultTokens.gutterLg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _BrandHeader(),
                    const Spacer(flex: 2),
                    if (state.status == LibraryStatus.permissionDenied)
                      _PermissionPanel(
                        limited: state.isLimited,
                        onRetry: () => state.isLimited
                            ? ref.read(libraryProvider.notifier).requestMore()
                            : _start(force: true),
                        onOpenSettings: () =>
                            ref.read(libraryProvider.notifier).openSettings(),
                      )
                    else if (state.status == LibraryStatus.error)
                      _ErrorPanel(
                        error: state.error,
                        onRetry: () => _start(force: true),
                      )
                    else
                      _ScanPanel(progress: state.progress),
                    const Spacer(flex: 3),
                    Text(
                      'ON-DEVICE · NOTHING IS UPLOADED',
                      textAlign: TextAlign.center,
                      style: ReelVaultTypography.monoSm.copyWith(
                        color: tokens.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: tokens.surfaceContainer,
            borderRadius: BorderRadius.circular(ReelVaultTokens.radiusLg),
            border: Border.all(
              color: tokens.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Icon(
            MaterialSymbols.movieFilled,
            size: 26,
            color: tokens.accent,
          ),
        ),
        const SizedBox(width: ReelVaultTokens.gutterMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'My Reels',
                style: ReelVaultTypography.headlineMd.copyWith(
                  letterSpacing: -0.4,
                ),
              ),
              Text(
                'Your gallery, in motion',
                style: ReelVaultTypography.labelMd.copyWith(
                  color: tokens.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ScanPanel extends StatelessWidget {
  const _ScanPanel({required this.progress});

  final GalleryScanProgress progress;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final stage = progress.stage;
    final title = switch (stage) {
      GalleryScanStage.permission => 'Preparing your library',
      GalleryScanStage.folders => 'Reading your folders',
      GalleryScanStage.videos => 'Scanning your videos',
      GalleryScanStage.finalizing => 'Building your feed',
      GalleryScanStage.done => 'Your reels are ready',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: ReelVaultTypography.headlineLg.copyWith(
            letterSpacing: -0.5,
            height: 1.05,
          ),
        ),
        const SizedBox(height: ReelVaultTokens.gutterSm),
        Text(
          progress.total > 0
              ? '${formatCount(progress.completed)} of ${formatCount(progress.total)} videos'
              : 'Your videos stay on this device.',
          style: ReelVaultTypography.bodyMd.copyWith(
            color: tokens.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: ReelVaultTokens.gutterLg),
        ClipRRect(
          borderRadius: BorderRadius.circular(ReelVaultTokens.radiusFull),
          child: SizedBox(
            height: 6,
            child: ColoredBox(
              color: tokens.surfaceContainerHigh,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: progress.fraction),
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOut,
                builder: (context, value, _) => FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: value.clamp(0.0, 1.0),
                  child: ColoredBox(color: tokens.accent),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: ReelVaultTokens.gutterLg),
        _ScanStep(
          icon: MaterialSymbols.folderOpen,
          label: 'Gallery access',
          detail: switch (stage) {
            GalleryScanStage.permission => 'Waiting for permission',
            _ => 'Access granted',
          },
          state: stage == GalleryScanStage.permission
              ? _StepState.active
              : _StepState.done,
        ),
        _ScanStep(
          icon: MaterialSymbols.folder,
          label: 'Reading folders',
          detail: progress.folderCount > 0
              ? '${progress.folderCount} folders found'
              : 'Looking for albums',
          state: switch (stage) {
            GalleryScanStage.permission => _StepState.waiting,
            GalleryScanStage.folders => _StepState.active,
            _ => _StepState.done,
          },
        ),
        _ScanStep(
          icon: MaterialSymbols.movie,
          label: 'Scanning videos',
          detail: progress.total > 0
              ? '${formatCount(progress.completed)} / ${formatCount(progress.total)}'
              : 'Counting videos',
          state: switch (stage) {
            GalleryScanStage.permission ||
            GalleryScanStage.folders => _StepState.waiting,
            GalleryScanStage.videos => _StepState.active,
            _ => _StepState.done,
          },
        ),
        _ScanStep(
          icon: MaterialSymbols.playArrow,
          label: 'Ready to play',
          detail: progress.stage == GalleryScanStage.done
              ? '${formatCount(progress.total)} videos ready'
              : 'Sorting and shuffling',
          state: switch (stage) {
            GalleryScanStage.finalizing => _StepState.active,
            GalleryScanStage.done => _StepState.done,
            _ => _StepState.waiting,
          },
        ),
        if (progress.discoveredFolders.isNotEmpty) ...[
          const SizedBox(height: ReelVaultTokens.gutterLg),
          Wrap(
            spacing: ReelVaultTokens.gutterXs,
            runSpacing: ReelVaultTokens.gutterXs,
            children: [
              for (final folder in progress.discoveredFolders.take(6))
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: ReelVaultTokens.gutterSm,
                    vertical: ReelVaultTokens.gutterXs,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.surfaceContainer,
                    borderRadius: BorderRadius.circular(
                      ReelVaultTokens.radiusFull,
                    ),
                    border: Border.all(
                      color: tokens.outlineVariant.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    folder,
                    style: ReelVaultTypography.labelSm.copyWith(
                      color: tokens.onSurfaceVariant,
                    ),
                  ),
                ),
              if (progress.discoveredFolders.length > 6)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: ReelVaultTokens.gutterSm,
                    vertical: ReelVaultTokens.gutterXs,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.surfaceContainer,
                    borderRadius: BorderRadius.circular(
                      ReelVaultTokens.radiusFull,
                    ),
                  ),
                  child: Text(
                    '+${progress.discoveredFolders.length - 6}',
                    style: ReelVaultTypography.labelSm.copyWith(
                      color: tokens.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

enum _StepState { waiting, active, done }

class _ScanStep extends StatelessWidget {
  const _ScanStep({
    required this.icon,
    required this.label,
    required this.detail,
    required this.state,
  });

  final IconData icon;
  final String label;
  final String detail;
  final _StepState state;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isActive = state == _StepState.active;
    final isDone = state == _StepState.done;
    final color = isActive
        ? tokens.accent
        : isDone
        ? tokens.onSurface
        : tokens.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: ReelVaultTokens.gutterSm),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            height: 28,
            child: isActive
                ? Padding(
                    padding: const EdgeInsets.all(5),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: tokens.accent,
                    ),
                  )
                : Icon(
                    isDone ? MaterialSymbols.checkCircleFilled : icon,
                    size: 22,
                    color: isDone ? tokens.accent : color,
                  ),
          ),
          const SizedBox(width: ReelVaultTokens.gutterMd),
          Expanded(
            child: Text(
              label,
              style: ReelVaultTypography.titleMd.copyWith(
                color: isDone || isActive
                    ? tokens.onSurface
                    : tokens.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            detail,
            style: ReelVaultTypography.monoSm.copyWith(
              color: isActive ? tokens.accent : tokens.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionPanel extends StatelessWidget {
  const _PermissionPanel({
    required this.limited,
    required this.onRetry,
    required this.onOpenSettings,
  });

  final bool limited;
  final VoidCallback onRetry;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: tokens.surfaceContainer,
            border: Border.all(
              color: tokens.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Icon(MaterialSymbols.lock, size: 30, color: tokens.accent),
        ),
        const SizedBox(height: ReelVaultTokens.gutterLg),
        Text(
          limited ? 'Only some videos are visible' : 'Gallery access needed',
          style: ReelVaultTypography.headlineLg.copyWith(
            letterSpacing: -0.5,
            height: 1.05,
          ),
        ),
        const SizedBox(height: ReelVaultTokens.gutterSm),
        Text(
          limited
              ? 'You allowed access to selected videos. Choose more videos to build your full reels feed.'
              : 'My Reels reads the videos already on your phone and groups them by the folders they live in. Nothing is uploaded.',
          style: ReelVaultTypography.bodyMd.copyWith(
            color: tokens.onSurfaceVariant,
            height: 1.45,
          ),
        ),
        const SizedBox(height: ReelVaultTokens.gutterLg),
        _PrimaryButton(
          label: limited ? 'Choose More Videos' : 'Allow Gallery Access',
          onTap: onRetry,
        ),
        const SizedBox(height: ReelVaultTokens.gutterSm),
        _SecondaryButton(label: 'Open Settings', onTap: onOpenSettings),
      ],
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'The gallery could not be read',
          style: ReelVaultTypography.headlineLg.copyWith(
            letterSpacing: -0.5,
            height: 1.05,
          ),
        ),
        const SizedBox(height: ReelVaultTokens.gutterSm),
        Text(
          error?.toString() ?? 'Please try again.',
          style: ReelVaultTypography.monoSm.copyWith(
            color: tokens.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: ReelVaultTokens.gutterLg),
        _PrimaryButton(label: 'Scan Again', onTap: onRetry),
      ],
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            vertical: ReelVaultTokens.gutterMd,
          ),
          decoration: BoxDecoration(
            color: tokens.accent,
            borderRadius: BorderRadius.circular(ReelVaultTokens.radiusFull),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: ReelVaultTypography.labelLg.copyWith(color: tokens.onAccent),
          ),
        ),
      ),
    );
  }
}

class _SecondaryButton extends StatelessWidget {
  const _SecondaryButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            vertical: ReelVaultTokens.gutterMd,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(ReelVaultTokens.radiusFull),
            border: Border.all(
              color: tokens.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: ReelVaultTypography.labelLg.copyWith(
              color: tokens.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
