import 'package:material_ui/material_ui.dart';
import 'package:hg_flutter/shared/theme/app_theme.dart';
import 'package:hg_flutter/shared/theme/tokens.dart';
import 'package:hg_flutter/shared/ui/app_text.dart';
import 'package:hg_flutter/shared/ui/icons/app_icon.dart';

class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.controller,
    this.label,
    this.placeholder,
    this.errorText,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.leadingIcon,
    this.maxLines = 1,
    this.onChanged,
    this.onSubmitted,
    this.fieldKey,
    this.semanticIdentifier,
  });

  final TextEditingController controller;
  final String? label;
  final String? placeholder;
  final String? errorText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final AppIconName? leadingIcon;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Key? fieldKey;
  final String? semanticIdentifier;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _obscured;

  @override
  void initState() {
    super.initState();
    _obscured = widget.obscureText;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          AppText(widget.label!, variant: AppTextVariant.label),
          const SizedBox(height: AppSpacing.xs),
        ],
        Semantics(
          identifier: widget.semanticIdentifier,
          label: widget.label ?? widget.placeholder,
          textField: true,
          child: TextField(
            key: widget.fieldKey,
            controller: widget.controller,
            obscureText: _obscured,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            maxLines: widget.obscureText ? 1 : widget.maxLines,
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
            style: TextStyle(fontSize: 15, color: colors.textPrimary),
            decoration: InputDecoration(
              hintText: widget.placeholder,
              hintStyle: TextStyle(color: colors.textMuted, fontSize: 15),
              filled: true,
              fillColor: colors.surface,
              constraints: const BoxConstraints(minHeight: 48),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 14,
              ),
              prefixIcon: widget.leadingIcon == null
                  ? null
                  : Padding(
                      padding: const EdgeInsets.only(left: 14, right: 10),
                      child: AppIcon(
                        widget.leadingIcon!,
                        size: 18,
                        color: colors.textMuted,
                      ),
                    ),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 44,
                minHeight: 44,
              ),
              suffixIcon: widget.obscureText
                  ? Semantics(
                      button: true,
                      toggled: !_obscured,
                      label: _obscured ? 'Show password' : 'Hide password',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _obscured = !_obscured),
                        // A fixed box keeps the icon pinned to the right edge.
                        // A plain Center would expand to the full field width
                        // and draw the icon in the middle.
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: Center(
                            child: AppIcon(
                              _obscured ? AppIconName.eye : AppIconName.eyeOff,
                              size: 18,
                              color: colors.textMuted,
                            ),
                          ),
                        ),
                      ),
                    )
                  : null,
              suffixIconConstraints: const BoxConstraints(
                minWidth: 44,
                minHeight: 44,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadii.md),
                borderSide: BorderSide(
                  color: hasError ? colors.danger : colors.border,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadii.md),
                borderSide: BorderSide(
                  color: hasError ? colors.danger : colors.primary,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: AppSpacing.xxs),
          Semantics(
            liveRegion: true,
            child: AppText(
              widget.errorText!,
              variant: AppTextVariant.caption,
              color: colors.danger,
            ),
          ),
        ],
      ],
    );
  }
}
