import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/app_shell.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/core/storage/local_store.dart';
import 'package:my_reels/features/library/domain/gallery_models.dart';
import 'package:my_reels/features/library/presentation/library_notifier.dart';
import 'package:my_reels/features/library/presentation/widgets/media_thumbnail.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

/// First-run experience: asks for gallery access and shows every scan step
/// (permission, folder discovery, per-album video scan) as it happens.
///
/// The step-by-step walkthrough is part of setting the app up, so it is shown
/// once. Later launches get a compact \"opening your reels\" state that hands
/// over as soon as the library is ready, because the same four-step list on
/// every start made the app feel like it had forgotten everything.
class GalleryLoadingScreen extends ConsumerStatefulWidget {
  const GalleryLoadingScreen({super.key});

  @override
  ConsumerState<GalleryLoadingScreen> createState() =>
      _GalleryLoadingScreenState();
}

class _GalleryLoadingScreenState extends ConsumerState<GalleryLoadingScreen> {
  static const String _scannedKey = 'library.scanned';

  bool _started = false;
  bool _navigating = false;
  bool _readyHandled = false;
  late final bool _isFirstRun;

  @override
  void initState() {
    super.initState();
    _isFirstRun = !LocalStore.instance.readBool(_scannedKey);
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  void _start({bool force = false}) {
    if (_started && !force) return;
    _started = true;
    ref.read(libraryProvider.notifier).load(force: force);
  }

  void _handleReady() {
    if (_readyHandled || !mounted) return;
    _readyHandled = true;
    // From now on the onboarding only comes back if the app really has no
    // library to show.
    LocalStore.instance.write(_scannedKey, true);
    Future<void>.delayed(
      _isFirstRun
          ? const Duration(milliseconds: 520)
          : const Duration(milliseconds: 140),
      _openApp,
    );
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
      if (next.isReady) _handleReady();
    });

    if (state.isReady) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _handleReady());
    }

    final Widget panel;
    if (state.status == LibraryStatus.permissionDenied) {
      panel = _PermissionPanel(
        limited: state.isLimited,
        onRetry: () => state.isLimited
            ? ref.read(libraryProvider.notifier).requestMore()
            : _start(force: true),
        onOpenSettings: () => ref.read(libraryProvider.notifier).openSettings(),
      );
    } else if (state.status == LibraryStatus.error) {
      panel = _ErrorPanel(
        error: state.error,
        onRetry: () => _start(force: true),
      );
    } else if (_isFirstRun) {
      panel = _ScanPanel(progress: state.progress);
    } else {
      panel = _QuickStartPanel(progress: state.progress);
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
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            vertical: ReelVaultTokens.gutterLg,
                          ),
                          child: panel,
                        ),
                      ),
                    ),
                    Text(
                      'TURKMENWERSIYA · ON-DEVICE · NOTHING IS UPLOADED',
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
        // The mark fills the tile on the app's dark shell; a white plate made
        // it look pasted on and shrank the logo.
        ClipRRect(
          borderRadius: BorderRadius.circular(ReelVaultTokens.radiusLg),
          child: ColoredBox(
            color: tokens.surfaceContainer,
            child: SizedBox(
              width: 52,
              height: 52,
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Image.asset(
                  'assets/images/my_reels_logo.png',
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                  semanticLabel: 'My Reels logo',
                ),
              ),
            ),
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
                'Your gallery, in motion · by TurkmenWersiya',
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

/// Big percentage ring shared by the first-run and resume states.
class _ScanRing extends StatelessWidget {
  const _ScanRing({
    required this.fraction,
    required this.size,
    required this.caption,
  });

  final double fraction;
  final double size;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final clamped = fraction.clamp(0.0, 1.0);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: clamped),
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => SizedBox(
              width: size,
              height: size,
              child: CircularProgressIndicator(
                value: value,
                strokeWidth: size > 120 ? 8 : 6,
                strokeCap: StrokeCap.round,
                backgroundColor: tokens.surfaceContainerHigh,
                valueColor: AlwaysStoppedAnimation<Color>(tokens.accent),
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${(clamped * 100).round()}%',
                style: ReelVaultTypography.headlineLg.copyWith(
                  fontSize: size > 120 ? 34 : 24,
                  height: 1,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                caption,
                style: ReelVaultTypography.monoSm.copyWith(
                  color: tokens.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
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
    final subtitle = progress.total > 0
        ? '${formatCount(progress.completed)} of ${formatCount(progress.total)} videos'
        : 'Your videos stay on this device.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: _ScanRing(
            fraction: progress.fraction,
            size: 132,
            caption: progress.folderCount > 0
                ? '${progress.folderCount} folders'
                : 'library',
          ),
        ),
        const SizedBox(height: ReelVaultTokens.gutterLg),
        Text(
          title,
          textAlign: TextAlign.center,
          style: ReelVaultTypography.headlineLg.copyWith(
            letterSpacing: -0.5,
            height: 1.05,
          ),
        ),
        const SizedBox(height: ReelVaultTokens.gutterSm),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: ReelVaultTypography.bodyMd.copyWith(
            color: tokens.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: ReelVaultTokens.gutterLg),
        ClipRRect(
          borderRadius: BorderRadius.circular(ReelVaultTokens.radiusLg),
          child: ColoredBox(
            color: tokens.surfaceContainerLow.withValues(alpha: 0.6),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: ReelVaultTokens.gutterMd,
                vertical: ReelVaultTokens.gutterSm,
              ),
              child: _ScanSteps(progress: progress),
            ),
          ),
        ),
        if (progress.discoveredFolders.isNotEmpty) ...[
          const SizedBox(height: ReelVaultTokens.gutterMd),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: ReelVaultTokens.gutterXs,
            runSpacing: ReelVaultTokens.gutterXs,
            children: [
              for (final folder in progress.discoveredFolders.take(4))
                _FolderChip(label: folder),
              if (progress.discoveredFolders.length > 4)
                _FolderChip(
                  label: '+${progress.discoveredFolders.length - 4}',
                  muted: true,
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Returning users get this instead of the walkthrough: it says what is
/// happening, not how the app works.
class _QuickStartPanel extends StatelessWidget {
  const _QuickStartPanel({required this.progress});

  final GalleryScanProgress progress;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final detail = progress.total > 0
        ? '${formatCount(progress.completed)} of ${formatCount(progress.total)} videos'
        : progress.folderCount > 0
        ? '${progress.folderCount} folders found'
        : 'Checking your gallery';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: _ScanRing(
            fraction: progress.fraction,
            size: 108,
            caption: 'library',
          ),
        ),
        const SizedBox(height: ReelVaultTokens.gutterLg),
        Text(
          'Opening your reels',
          textAlign: TextAlign.center,
          style: ReelVaultTypography.headlineMd.copyWith(height: 1.1),
        ),
        const SizedBox(height: ReelVaultTokens.gutterSm),
        Text(
          detail,
          textAlign: TextAlign.center,
          style: ReelVaultTypography.bodyMd.copyWith(
            color: tokens.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _FolderChip extends StatelessWidget {
  const _FolderChip({required this.label, this.muted = false});

  final String label;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: ReelVaultTokens.gutterSm,
        vertical: ReelVaultTokens.gutterXs,
      ),
      decoration: BoxDecoration(
        color: tokens.surfaceContainer,
        borderRadius: BorderRadius.circular(ReelVaultTokens.radiusFull),
        border: Border.all(color: tokens.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: ReelVaultTypography.labelSm.copyWith(
          color: muted ? tokens.onSurfaceVariant : tokens.onSurface,
        ),
      ),
    );
  }
}

enum _StepState { waiting, active, done }

/// The four scan steps as a tidy checklist: a divider between rows reads much
/// more clearly at this size than a connector line squeezed into the gap.
class _ScanSteps extends StatelessWidget {
  const _ScanSteps({required this.progress});

  final GalleryScanProgress progress;

  @override
  Widget build(BuildContext context) {
    final stage = progress.stage;
    final steps = <Widget>[
      _ScanStep(
        icon: MaterialSymbols.folderOpen,
        label: 'Gallery access',
        detail: stage == GalleryScanStage.permission ? 'Waiting' : 'Granted',
        state: stage == GalleryScanStage.permission
            ? _StepState.active
            : _StepState.done,
      ),
      _ScanStep(
        icon: MaterialSymbols.folder,
        label: 'Reading folders',
        detail: progress.folderCount > 0
            ? '${progress.folderCount} found'
            : 'Looking',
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
            : 'Counting',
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
        detail: stage == GalleryScanStage.done
            ? '${formatCount(progress.total)} ready'
            : 'Sorting',
        state: switch (stage) {
          GalleryScanStage.finalizing => _StepState.active,
          GalleryScanStage.done => _StepState.done,
          _ => _StepState.waiting,
        },
      ),
    ];

    final tokens = context.tokens;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < steps.length; index++) ...[
          if (index > 0)
            Divider(
              height: 1,
              indent: 38,
              color: tokens.outlineVariant.withValues(alpha: 0.22),
            ),
          steps[index],
        ],
      ],
    );
  }
}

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

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ReelVaultTokens.gutterSm,
        vertical: 10,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            height: 22,
            // The ring above already animates; a second spinner in the row
            // froze on a single frame and read as a stray dot.
            child: Icon(
              isDone ? MaterialSymbols.checkCircleFilled : icon,
              size: 19,
              color: isDone || isActive
                  ? tokens.accent
                  : tokens.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: ReelVaultTokens.gutterSm),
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
          const SizedBox(width: ReelVaultTokens.gutterSm),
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
