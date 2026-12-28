import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/role_tabs.dart';
import '../../services/api_errors.dart';
import '../../services/auth_service.dart';
import '../../services/validation.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_text.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/form_screen.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/tappable.dart';

const _codeLength = 6;
const _resendSeconds = 30;

enum _Step { email, code, password }

/// Lupa kata sandi: email → kode 6 digit → kata sandi baru, lalu langsung masuk.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  ConsumerState<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _emailField = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  _Step _step = _Step.email;
  bool _busy = false;
  int _wait = 0;
  Timer? _timer;

  String get _email => _emailField.text.trim().toLowerCase();

  @override
  void dispose() {
    _timer?.cancel();
    for (final controller in [_emailField, _code, _password, _confirm]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    _wait = _resendSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _wait--);
      if (_wait == 0) timer.cancel();
    });
  }

  Future<bool> _sendCode() async {
    setState(() => _busy = true);
    try {
      await ref.read(authProvider).requestPasswordReset(_email);
      if (!mounted) return false;
      setState(() {
        _startCountdown();
        _step = _Step.code;
      });
      return true;
    } on Exception catch (error) {
      if (mounted) await showAlert(context, 'Kode belum terkirim', errorMessage(error));
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    if (await _sendCode() && mounted) {
      await showAlert(
        context,
        'Kode dikirim ulang',
        'Cek kembali $_email ya.',
        kind: AlertKind.success,
      );
    }
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final session = await ref
          .read(authProvider)
          .resetPassword(_email, _code.text, _password.text);
      if (!mounted) return;
      await showAlert(
        context,
        'Kata sandi berhasil diubah',
        'Kamu sudah masuk dengan kata sandi baru.',
        kind: AlertKind.success,
      );
      if (mounted) context.go(session.role.tabs.home);
    } on Exception catch (error) {
      if (!mounted) return;
      await showAlert(context, 'Kata sandi belum diubah', errorMessage(error));
      if (!mounted) return;
      setState(() {
        _code.clear();
        _step = _Step.code;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _refresh(String _) => setState(() {});

  @override
  Widget build(BuildContext context) => switch (_step) {
    _Step.email => _buildEmail(),
    _Step.code => _buildCode(),
    _Step.password => _buildPassword(),
  };

  Widget _buildEmail() {
    return FormScreen(
      key: const ValueKey(_Step.email),
      title: 'Lupa kata sandi?',
      subtitle:
          'Tenang, masukkan email akunmu. Kami kirimkan kode verifikasi (cek juga folder spam).',
      children: [
        AppTextField(
          label: 'Email',
          icon: Feather.mail,
          placeholder: 'johndoe@example.com',
          controller: _emailField,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          textInputAction: TextInputAction.done,
          onChanged: _refresh,
        ),
        PrimaryButton(
          title: _busy ? 'Mengirim…' : 'Kirim Kode',
          onPressed: isEmail(_email) && !_busy ? _sendCode : null,
        ),
      ],
    );
  }

  Widget _buildCode() {
    final canResend = _wait == 0 && !_busy;
    return FormScreen(
      key: const ValueKey(_Step.code),
      title: 'Masukkan kode',
      subtitle: 'Kode $_codeLength digit sudah dikirim ke $_email.',
      onBack: () => setState(() => _step = _Step.email),
      children: [
        _CodeField(controller: _code, onChanged: _refresh),
        Center(
          child: Tappable(
            onTap: canResend ? _resend : null,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: AppText(
                _wait > 0 ? 'Kirim ulang dalam $_wait detik' : 'Kirim ulang kode',
                variant: AppTextVariant.link,
                color: canResend ? AppColors.primary : AppColors.textMuted,
              ),
            ),
          ),
        ),
        PrimaryButton(
          title: 'Verifikasi',
          onPressed: _code.text.length == _codeLength
              ? () => setState(() => _step = _Step.password)
              : null,
        ),
      ],
    );
  }

  Widget _buildPassword() {
    final mismatch = _confirm.text.isNotEmpty && _confirm.text != _password.text;
    final valid = _password.text.length >= minPasswordLength && _confirm.text == _password.text;
    return FormScreen(
      key: const ValueKey(_Step.password),
      title: 'Buat kata sandi baru',
      subtitle: 'Gunakan kata sandi yang kuat dan belum pernah dipakai.',
      onBack: () => setState(() => _step = _Step.code),
      children: [
        AppTextField(
          label: 'Kata Sandi Baru',
          icon: Feather.lock,
          placeholder: 'Minimal $minPasswordLength karakter',
          controller: _password,
          password: true,
          autofillHints: const [AutofillHints.newPassword],
          onChanged: _refresh,
        ),
        AppTextField(
          label: 'Konfirmasi Kata Sandi',
          icon: Feather.lock,
          placeholder: 'Ulangi kata sandi',
          controller: _confirm,
          password: true,
          autofillHints: const [AutofillHints.newPassword],
          textInputAction: TextInputAction.done,
          error: mismatch ? 'Kata sandi tidak sama' : null,
          onChanged: _refresh,
        ),
        PrimaryButton(
          title: _busy ? 'Menyimpan…' : 'Simpan Kata Sandi',
          onPressed: valid && !_busy ? _save : null,
        ),
      ],
    );
  }
}

/// Enam kotak angka; kolom ketik aslinya transparan di atas kotak-kotak itu.
class _CodeField extends StatelessWidget {
  const _CodeField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final code = controller.text;
    return SizedBox(
      height: 58,
      child: Stack(
        children: [
          ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 8,
              children: [
                for (var i = 0; i < _codeLength; i++)
                  Flexible(
                    child: Container(
                      width: 46,
                      height: 58,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: i == code.length ? Colors.white : AppColors.inputBackground,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: i == code.length ? AppColors.primary : AppColors.inputBackground,
                          width: 2,
                        ),
                      ),
                      child: AppText(
                        i < code.length ? code[i] : '',
                        style: AppFonts.heading(26, height: 34, color: AppColors.primaryDark),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Positioned.fill(
            child: Semantics(
              label: 'Kode $_codeLength digit',
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                autofocus: true,
                expands: true,
                maxLines: null,
                showCursor: false,
                enableInteractiveSelection: false,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(_codeLength),
                ],
                style: const TextStyle(color: Colors.transparent),
                decoration: const InputDecoration(border: InputBorder.none),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
