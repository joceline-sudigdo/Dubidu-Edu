import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';
import 'app_text_field.dart';
import 'primary_button.dart';
import 'tappable.dart';

const _backdrop = Color(0x731E3250);

enum AlertKind {
  info(Feather.info, AppColors.primarySoft, AppColors.primary),
  success(Feather.check, AppColors.greenSoft, AppColors.green),
  confirm(Feather.helpCircle, AppColors.yellowSoft, AppColors.yellowDark),
  edit(Feather.edit2, AppColors.primarySoft, AppColors.primary);

  const AlertKind(this.icon, this.background, this.foreground);

  final IconData icon;
  final Color background;
  final Color foreground;
}

/// Popup pemberitahuan. Selesai saat ditutup.
Future<void> showAlert(
  BuildContext context,
  String title,
  String message, {
  AlertKind kind = AlertKind.info,
}) => _showPopup<void>(
  context,
  title,
  message,
  kind,
  (context) => [PrimaryButton(title: 'OK', onPressed: () => Navigator.of(context).pop())],
);

/// Popup pertanyaan. `true` hanya kalau tombol [confirm] ditekan.
Future<bool> showConfirm(
  BuildContext context,
  String title,
  String message, {
  required String confirm,
  String cancel = 'Batal',
  bool destructive = false,
  AlertKind kind = AlertKind.confirm,
}) async =>
    await _showPopup<bool>(
      context,
      title,
      message,
      kind,
      (context) => [
        PrimaryButton(
          title: confirm,
          color: destructive ? AppColors.red : AppColors.primary,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        SoftButton(title: cancel, onTap: () => Navigator.of(context).pop(false)),
      ],
    ) ??
    false;

/// Popup isian satu kolom. `null` kalau dibatalkan. [validate] mengembalikan pesan salah.
Future<String?> showPrompt(
  BuildContext context, {
  required String title,
  required String label,
  String message = '',
  String initial = '',
  String? placeholder,
  String submit = 'Simpan',
  bool password = false,
  bool destructive = false,
  bool multiline = false,
  int? maxLength,
  TextInputType? keyboardType,
  String? Function(String value)? validate,
}) => _showPopup<String>(
  context,
  title,
  message,
  AlertKind.edit,
  (context) => [
    _PromptForm(
      label: label,
      initial: initial,
      placeholder: placeholder,
      submit: submit,
      password: password,
      destructive: destructive,
      multiline: multiline,
      maxLength: maxLength,
      keyboardType: keyboardType,
      validate: validate,
    ),
  ],
);

class _PromptForm extends StatefulWidget {
  const _PromptForm({
    required this.label,
    required this.initial,
    required this.placeholder,
    required this.submit,
    required this.password,
    required this.destructive,
    required this.multiline,
    required this.maxLength,
    required this.keyboardType,
    required this.validate,
  });

  final String label;
  final String initial;
  final String? placeholder;
  final String submit;
  final bool password;
  final bool destructive;
  final bool multiline;
  final int? maxLength;
  final TextInputType? keyboardType;
  final String? Function(String value)? validate;

  @override
  State<_PromptForm> createState() => _PromptFormState();
}

class _PromptFormState extends State<_PromptForm> {
  late final _controller = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    // kata sandi boleh diawali atau diakhiri spasi
    final value = widget.password ? _controller.text : _controller.text.trim();
    final error = widget.validate?.call(value);
    if (error != null) return setState(() => _error = error);
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 10,
    children: [
      AppTextField(
        label: widget.label,
        controller: _controller,
        placeholder: widget.placeholder,
        password: widget.password,
        multiline: widget.multiline,
        maxLength: widget.maxLength,
        keyboardType: widget.keyboardType,
        textInputAction: widget.multiline ? null : TextInputAction.done,
        error: _error,
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _submit(),
      ),
      const SizedBox(height: 2),
      PrimaryButton(
        title: widget.submit,
        color: widget.destructive ? AppColors.red : AppColors.primary,
        onPressed: _submit,
      ),
      SoftButton(title: 'Batal', onTap: () => Navigator.of(context).pop()),
    ],
  );
}

Future<T?> _showPopup<T>(
  BuildContext context,
  String title,
  String message,
  AlertKind kind,
  List<Widget> Function(BuildContext context) buttons,
) => showGeneralDialog<T>(
  context: context,
  barrierDismissible: true,
  barrierLabel: 'Tutup',
  barrierColor: _backdrop,
  transitionDuration: const Duration(milliseconds: 200),
  transitionBuilder: (context, animation, _, child) => FadeTransition(
    opacity: animation,
    child: ScaleTransition(
      scale: Tween(
        begin: 0.95,
        end: 1.0,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
      child: child,
    ),
  ),
  pageBuilder: (context, _, _) => SafeArea(
    child: Center(
      child: SingleChildScrollView(
        // naik saat keyboard terbuka
        padding: const EdgeInsets.all(28) + MediaQuery.viewInsetsOf(context),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 380),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            boxShadow: AppShadow.clay,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: title,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: kind.background,
                      child: Icon(kind.icon, size: 28, color: kind.foreground),
                    ),
                    AppText(
                      title,
                      textAlign: TextAlign.center,
                      style: AppFonts.heading(20, height: 28),
                    ),
                    if (message.isNotEmpty)
                      AppText(message, textAlign: TextAlign.center, color: AppColors.textSecondary),
                    const SizedBox(height: 4),
                    ...buttons(context),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  ),
);

class SheetOption<T> {
  const SheetOption({
    required this.value,
    required this.label,
    required this.icon,
    this.sublabel,
    this.destructive = false,
  });

  final T value;
  final String label;
  final IconData icon;
  final String? sublabel;
  final bool destructive;
}

/// Pilihan dari bawah layar. `null` kalau ditutup tanpa memilih.
Future<T?> showOptions<T>(
  BuildContext context, {
  required String title,
  required List<SheetOption<T>> options,
}) => showModalBottomSheet<T>(
  context: context,
  backgroundColor: Colors.white,
  barrierColor: _backdrop,
  useRootNavigator: true, // di atas tab juga
  isScrollControlled: true,
  constraints: const BoxConstraints(maxWidth: maxContentWidth),
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
  ),
  builder: (context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: AppColors.disabled,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 6),
          AppText(title, style: AppFonts.heading(17, height: 24)),
          for (final option in options)
            Tappable(
              onTap: () => Navigator.of(context).pop(option.value),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
                child: Row(
                  spacing: 14,
                  children: [
                    CircleAvatar(
                      radius: 19,
                      backgroundColor: option.destructive
                          ? AppColors.redSoft
                          : AppColors.primarySoft,
                      child: Icon(
                        option.icon,
                        size: 18,
                        color: option.destructive ? AppColors.red : AppColors.primary,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            option.label,
                            maxLines: 1,
                            style: AppFonts.bodyBold(
                              16,
                              color: option.destructive ? AppColors.red : null,
                            ),
                          ),
                          if (option.sublabel != null)
                            AppText(option.sublabel!, maxLines: 1, variant: AppTextVariant.caption),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 4),
          SoftButton(title: 'Tutup', onTap: () => Navigator.of(context).pop()),
        ],
      ),
    ),
  ),
);
