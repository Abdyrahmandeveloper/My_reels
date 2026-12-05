import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_reels/core/icons/material_symbols.dart';
import 'package:my_reels/features/search/domain/search_models.dart';
import 'package:my_reels/features/search/presentation/search_notifier.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class SearchHeaderBar extends ConsumerStatefulWidget {
  const SearchHeaderBar({super.key});

  @override
  ConsumerState<SearchHeaderBar> createState() => _SearchHeaderBarState();
}

class _SearchHeaderBarState extends ConsumerState<SearchHeaderBar> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _hasFocus = false;
  int _handledFocusRequest = 0;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: ref.read(searchNotifierProvider).query,
    );
    _focusNode = FocusNode()..addListener(_handleFocusChange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusIfRequested();
    });
  }

  void _focusIfRequested() {
    final request = ref.read(searchFocusRequestProvider);
    if (request == _handledFocusRequest) return;
    _handledFocusRequest = request;
    _focusNode.requestFocus();
    SystemChannels.textInput.invokeMethod<void>('TextInput.show');
  }

  void _handleFocusChange() {
    if (_hasFocus != _focusNode.hasFocus) {
      setState(() => _hasFocus = _focusNode.hasFocus);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    ref.listen<int>(searchFocusRequestProvider, (previous, next) {
      if (next <= (previous ?? 0)) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focusIfRequested();
      });
    });
    final hasQuery = ref.watch(
      searchNotifierProvider.select((s) => s.query.isNotEmpty),
    );

    return ColoredBox(
      color: tokens.surface,
      child: Padding(
        padding: const EdgeInsets.only(
          top: ReelVaultTokens.gutterLg,
          bottom: ReelVaultTokens.gutterMd,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: ReelVaultTokens.gutterLg,
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(
                  horizontal: ReelVaultTokens.gutterMd,
                  vertical: ReelVaultTokens.gutterSm,
                ),
                decoration: BoxDecoration(
                  color: tokens.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(ReelVaultTokens.radiusLg),
                  border: Border.all(
                    color: _hasFocus
                        ? tokens.accent.withValues(alpha: 0.7)
                        : tokens.outlineVariant.withValues(alpha: 0.5),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      MaterialSymbols.search,
                      size: 20,
                      color: tokens.onSurfaceVariant,
                    ),
                    const SizedBox(width: ReelVaultTokens.gutterSm),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        focusNode: _focusNode,
                        onChanged: (value) => ref
                            .read(searchNotifierProvider.notifier)
                            .setQuery(value),
                        style: ReelVaultTypography.bodyMd.copyWith(
                          color: tokens.onSurface,
                        ),
                        cursorColor: tokens.accent,
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                          border: InputBorder.none,
                          hintText: 'Search #tags, folders, dates...',
                          hintStyle: ReelVaultTypography.bodyMd.copyWith(
                            color: tokens.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                    if (hasQuery) ...[
                      const SizedBox(width: ReelVaultTokens.gutterSm),
                      Semantics(
                        button: true,
                        label: 'Clear search',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            _controller.clear();
                            ref
                                .read(searchNotifierProvider.notifier)
                                .clearQuery();
                            _focusNode.requestFocus();
                          },
                          child: Icon(
                            MaterialSymbols.close,
                            size: 18,
                            color: tokens.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: ReelVaultTokens.gutterMd),
            const _ExploreFilterPills(),
          ],
        ),
      ),
    );
  }
}

class _ExploreFilterPills extends ConsumerWidget {
  const _ExploreFilterPills();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pills = ref.watch(searchNotifierProvider.select((s) => s.pills));
    final selectedId = ref.watch(
      searchNotifierProvider.select((s) => s.selectedFilterId),
    );

    return SizedBox(
      height: 28,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: ReelVaultTokens.gutterLg,
        ),
        itemCount: pills.length,
        separatorBuilder: (_, _) =>
            const SizedBox(width: ReelVaultTokens.gutterSm),
        itemBuilder: (context, index) {
          final pill = pills[index];
          final isSelected = pill.id == selectedId;
          return _ExplorePillChip(
            pill: pill,
            isSelected: isSelected,
            onTap: () =>
                ref.read(searchNotifierProvider.notifier).selectFilter(pill.id),
          );
        },
      ),
    );
  }
}

class _ExplorePillChip extends StatelessWidget {
  const _ExplorePillChip({
    required this.pill,
    required this.isSelected,
    required this.onTap,
  });

  final ExploreFilterPill pill;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    final Color backgroundColor = isSelected
        ? tokens.onSurface
        : tokens.surfaceContainerHigh;
    final Color textColor = isSelected
        ? tokens.surface
        : (pill.isHashtag ? tokens.accent : tokens.onSurface);
    final Border? border = isSelected
        ? null
        : Border.all(
            color: pill.isHashtag
                ? tokens.accent.withValues(alpha: 0.4)
                : tokens.outlineVariant.withValues(alpha: 0.5),
            width: 1,
          );

    return Semantics(
      button: true,
      selected: isSelected,
      label: pill.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(
            horizontal: ReelVaultTokens.gutterMd,
            vertical: ReelVaultTokens.gutterXs,
          ),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(ReelVaultTokens.radiusFull),
            border: border,
          ),
          child: Text(
            pill.label,
            style: ReelVaultTypography.labelMd.copyWith(color: textColor),
          ),
        ),
      ),
    );
  }
}
