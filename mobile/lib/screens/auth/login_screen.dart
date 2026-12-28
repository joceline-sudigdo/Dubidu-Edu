import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/demo_accounts.dart';
import '../../router/role_tabs.dart';
import '../../services/api_client.dart';
import '../../services/api_errors.dart';
import '../../services/auth_service.dart';
import '../../services/session.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_text.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/form_screen.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/tappable.dart';

/// Semua peran masuk dari sini; akun psikolog dibuat oleh admin.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _contact = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    ref.read(apiProvider).warmUp();
  }

  @override
  void dispose() {
    _contact.dispose();
    _password.dispose();
    super.dispose();
  }

  bool get _canSubmit => _contact.text.trim().isNotEmpty && _password.text.isNotEmpty && !_busy;

  Future<void> _signIn(String contact, String password) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final session = await ref.read(authProvider).signIn(contact, password);
      if (mounted) context.go(session.role.tabs.home);
    } on Exception catch (error) {
      if (mounted) setState(() => _error = errorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _submit() {
    if (_canSubmit) _signIn(_contact.text, _password.text);
  }

  Future<void> _tryDemo() async {
    final account = await showOptions(
      context,
      title: 'Coba dengan akun demo',
      options: [
        for (final account in demoAccounts)
          SheetOption(
            value: account,
            label: account.name,
            sublabel: '${_roleLabel(account.role)} · ${account.email}',
            icon: _roleIcon(account.role),
          ),
      ],
    );
    if (account != null && mounted) await _signIn(account.email, account.password);
  }

  @override
  Widget build(BuildContext context) {
    return FormScreen(
      title: 'Selamat datang!',
      subtitle: 'Masuk untuk melanjutkan pendampingan si kecil dengan penuh kehangatan.',
      showBack: false,
      children: [
        AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              AppTextField(
                label: 'Email atau nomor HP',
                icon: Feather.mail,
                placeholder: 'johndoe@example.com',
                controller: _contact,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.username],
                onChanged: (_) => setState(() {}),
              ),
              AppTextField(
                label: 'Kata Sandi',
                icon: Feather.lock,
                placeholder: 'Masukkan kata sandi',
                controller: _password,
                password: true,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                error: _error,
                onChanged: (_) => setState(() => _error = null),
                onSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Tappable(
            onTap: () => context.push('/lupa-sandi'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: AppText(
                'Lupa kata sandi?',
                style: AppFonts.body(15, height: 22, color: AppColors.red),
              ),
            ),
          ),
        ),
        PrimaryButton(title: _busy ? 'Masuk…' : 'Login', onPressed: _canSubmit ? _submit : null),
        Row(
          spacing: 12,
          children: [
            const Expanded(child: Divider(color: AppColors.border, height: 1)),
            AppText('atau', style: AppFonts.body(15, color: AppColors.textSecondary)),
            const Expanded(child: Divider(color: AppColors.border, height: 1)),
          ],
        ),
        Tappable(
          onTap: _busy ? null : _tryDemo,
          borderRadius: BorderRadius.circular(28),
          child: Container(
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              boxShadow: AppShadow.soft,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 12,
              children: [
                const Icon(Feather.user, size: 22, color: AppColors.primary),
                Flexible(
                  child: AppText('Coba dengan Akun Demo', maxLines: 1, style: AppFonts.body(17)),
                ),
              ],
            ),
          ),
        ),
        AuthFooter(
          question: 'Belum punya akun?',
          action: 'Daftar di sini',
          onTap: () => context.push('/register'),
        ),
      ],
    );
  }
}

/// "Belum punya akun? Daftar di sini"
class AuthFooter extends StatelessWidget {
  const AuthFooter({super.key, required this.question, required this.action, required this.onTap});

  final String question;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        AppText(question, color: AppColors.textSecondary),
        Tappable(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: AppText(action, variant: AppTextVariant.link),
          ),
        ),
      ],
    );
  }
}

String _roleLabel(UserRole role) => switch (role) {
  UserRole.parent => 'Orang Tua',
  UserRole.teacher => 'Shadow Teacher',
  UserRole.psychologist => 'Psikolog',
};

IconData _roleIcon(UserRole role) => switch (role) {
  UserRole.parent => Feather.users,
  UserRole.teacher => Feather.bookOpen,
  UserRole.psychologist => Feather.activity,
};
