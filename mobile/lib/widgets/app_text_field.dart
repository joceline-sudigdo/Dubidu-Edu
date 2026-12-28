import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';

class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.placeholder,
    this.icon,
    this.password = false,
    this.multiline = false,
    this.maxLength,
    this.error,
    this.onChanged,
    this.onSubmitted,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction,
    this.autofillHints,
    this.inputFormatters,
  });

  final String label;
  final TextEditingController controller;

  /// Keterangan kecil di sebelah label.
  final String? hint;
  final String? placeholder;
  final IconData? icon;
  final bool password;
  final bool multiline;
  final int? maxLength;
  final String? error;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(widget.multiline ? AppRadius.md : 28),
      borderSide: BorderSide(color: color, width: 1.5),
    );
    final hasError = widget.error != null;
    final idle = border(hasError ? AppColors.red : AppColors.inputBackground);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text.rich(
              TextSpan(
                text: widget.label,
                children: [
                  if (widget.hint != null)
                    TextSpan(
                      text: ' ${widget.hint}',
                      style: AppFonts.body(15, height: 22, color: AppColors.textSecondary),
                    ),
                ],
              ),
              style: AppFonts.bodyBold(16, height: 22),
            ),
          ),
        ),
        Semantics(
          label: widget.label,
          child: TextField(
            controller: widget.controller,
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
            obscureText: widget.password && _hidden,
            autocorrect: !widget.password,
            enableSuggestions: !widget.password,
            keyboardType: widget.multiline ? TextInputType.multiline : widget.keyboardType,
            textCapitalization: widget.textCapitalization,
            textInputAction:
                widget.textInputAction ??
                (widget.multiline ? TextInputAction.newline : TextInputAction.next),
            autofillHints: widget.autofillHints,
            inputFormatters: widget.inputFormatters,
            minLines: widget.multiline ? 4 : null,
            maxLines: widget.multiline ? 8 : 1,
            maxLength: widget.maxLength,
            style: AppFonts.body(16),
            decoration: InputDecoration(
              filled: true,
              fillColor: WidgetStateColor.resolveWith(
                (states) =>
                    states.contains(WidgetState.focused) ? Colors.white : AppColors.inputBackground,
              ),
              hoverColor: Colors.transparent,
              counterText: '',
              hintText: widget.placeholder,
              hintStyle: AppFonts.body(16, color: AppColors.placeholder),
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              prefixIcon: widget.icon == null
                  ? null
                  : Padding(
                      padding: const EdgeInsets.only(left: 20, right: 14),
                      child: Icon(widget.icon, size: 22, color: AppColors.textSecondary),
                    ),
              suffixIcon: widget.password
                  ? Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: IconButton(
                        tooltip: _hidden ? 'Tampilkan kata sandi' : 'Sembunyikan kata sandi',
                        onPressed: () => setState(() => _hidden = !_hidden),
                        icon: Icon(
                          _hidden ? Feather.eye : Feather.eyeOff,
                          size: 22,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    )
                  : null,
              enabledBorder: idle,
              border: idle,
              focusedBorder: border(hasError ? AppColors.red : AppColors.primary),
            ),
          ),
        ),
        if (hasError)
          Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: AppText(widget.error!, variant: AppTextVariant.caption, color: AppColors.red),
            ),
          ),
      ],
    );
  }
}
