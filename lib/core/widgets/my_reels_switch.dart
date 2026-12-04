import 'package:flutter/material.dart';
import 'package:my_reels/theme/reel_vault_tokens.dart';

class MyReelsSwitch extends StatelessWidget {
  const MyReelsSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    final toggle = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        width: 44,
        height: 24,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: value ? tokens.accent : tokens.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(ReelVaultTokens.radiusFull),
          border: value
              ? null
              : Border.all(color: tokens.outlineVariant, width: 1),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: value ? tokens.onAccent : tokens.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );

    if (semanticLabel == null) return toggle;

    return Semantics(toggled: value, label: semanticLabel, child: toggle);
  }
}
