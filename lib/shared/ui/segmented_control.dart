import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/motion/motion_tokens.dart';

final class SegmentOption<T> {
  const SegmentOption({
    required this.value,
    required this.label,
    this.semanticIdentifier,
  });

  final T value;
  final String label;
  final String? semanticIdentifier;
}

class SegmentedControl<T> extends StatelessWidget {
  const SegmentedControl({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<SegmentOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final selectedIndex = options.indexWhere((o) => o.value == selected);
    final safeIndex = selectedIndex < 0 ? 0 : selectedIndex;
    final reduced = MotionTokens.reduceMotion(context);

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: colors.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final count = options.isEmpty ? 1 : options.length;
          final segmentWidth = constraints.maxWidth / count;
          return Stack(
            children: [
              Positioned.fill(
                child: AnimatedAlign(
                  alignment: Alignment(
                    count <= 1 ? 0 : -1 + (2 * safeIndex / (count - 1)),
                    0,
                  ),
                  duration: reduced ? Duration.zero : MotionTokens.normal,
                  curve: MotionTokens.editorial,
                  child: Container(
                    width: segmentWidth,
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final option in options)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: option.value == selected,
                        label: option.label,
                        identifier: option.semanticIdentifier,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onChanged(option.value),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 44),
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.xs,
                                  vertical: AppSpacing.xs,
                                ),
                                child: Text(
                                  option.label,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: option.value == selected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: option.value == selected
                                        ? colors.textPrimary
                                        : colors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
