import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/registration.dart';
import '../../services/api_client.dart';
import '../../services/auth_service.dart';
import '../../services/validation.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_text.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/form_screen.dart';
import '../../widgets/link_text.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/tappable.dart';
import 'login_screen.dart';

/// Langkah awal pendaftaran: peran dan akun.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  late final _name = TextEditingController(text: ref.read(registrationProvider).fullName);
  late final _contact = TextEditingController(text: ref.read(registrationProvider).contact);
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _teacher = false;
  bool _agreed = false;
  bool _checking = false;

  String? _nameError;
  String? _contactError;
  String? _passwordError;
  String? _confirmError;
  String? _agreedError;

  @override
  void initState() {
    super.initState();
    ref.read(apiProvider).warmUp();
  }

  @override
  void dispose() {
    for (final controller in [_name, _contact, _password, _confirm]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _nameError = requiredError(_name.text, 'Nama lengkap', min: 2);
      _contactError = contactError(_contact.text);
      _passwordError = _password.text.length < minPasswordLength
          ? 'Kata sandi minimal $minPasswordLength karakter.'
          : null;
      _confirmError = _confirm.text.isEmpty
          ? 'Ulangi kata sandi.'
          : _confirm.text != _password.text
          ? 'Kata sandi tidak sama.'
          : null;
      // shadow teacher menyetujui S&K di halaman tersendiri pada langkah berikutnya
      _agreedError = _teacher || _agreed
          ? null
          : 'Setujui Syarat & Ketentuan dan Kebijakan Privasi untuk melanjutkan.';
    });
    final errors = [_nameError, _contactError, _passwordError, _confirmError, _agreedError];
    if (errors.any((error) => error != null)) return;

    // email/HP yang sudah terdaftar langsung diberi tahu di langkah ini
    setState(() => _checking = true);
    final taken = await ref.read(authProvider).contactTaken(_contact.text);
    if (!mounted) return;
    setState(() {
      _checking = false;
      _contactError = taken;
    });
    if (taken != null) return;

    final form = ref.read(registrationProvider)
      ..fullName = _name.text.trim()
      ..contact = _contact.text.trim()
      ..password = _password.text
      ..contactError = null;
    await context.push(_teacher ? '/daftar-teacher/syarat' : '/parent/identity');
    // dikembalikan dari langkah terakhir karena email/HP ternyata sudah terdaftar
    if (mounted && form.contactError != null) {
      setState(() => _contactError = form.contactError);
      form.contactError = null;
    }
  }

  void _toggleAgreed() => setState(() {
    _agreed = !_agreed;
    _agreedError = null;
  });

  @override
  Widget build(BuildContext context) {
    final longEnough = _password.text.length >= minPasswordLength;
    final mismatch = _confirm.text.isNotEmpty && _confirm.text != _password.text;

    return FormScreen(
      title: 'Buat akun baru',
      subtitle: 'Ayo! Pilih peran kamu di Dubidu.',
      children: [
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: _RoleCard(
                label: 'Orang Tua',
                icon: Feather.users,
                selected: !_teacher,
                onTap: () => setState(() => _teacher = false),
              ),
            ),
            Expanded(
              child: _RoleCard(
                label: 'Shadow Teacher',
                icon: Feather.bookOpen,
                selected: _teacher,
                onTap: () => setState(() => _teacher = true),
              ),
            ),
          ],
        ),
        AppTextField(
          label: 'Nama Lengkap',
          icon: Feather.user,
          placeholder: 'Contoh: John Doe',
          controller: _name,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.name],
          error: _nameError,
          onChanged: (_) => setState(() => _nameError = null),
        ),
        AppTextField(
          label: 'Email atau nomor HP',
          icon: Feather.mail,
          placeholder: 'johndoe@example.com',
          controller: _contact,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          error: _contactError,
          onChanged: (_) => setState(() => _contactError = null),
        ),
        AppTextField(
          label: 'Kata Sandi',
          icon: Feather.lock,
          placeholder: 'Masukkan kata sandi',
          controller: _password,
          password: true,
          autofillHints: const [AutofillHints.newPassword],
          error: _passwordError,
          onChanged: (_) => setState(() => _passwordError = null),
        ),
        AppTextField(
          label: 'Konfirmasi Kata Sandi',
          icon: Feather.lock,
          placeholder: 'Masukkan kata sandi',
          controller: _confirm,
          password: true,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.newPassword],
          error: _confirmError ?? (mismatch ? 'Kata sandi tidak sama.' : null),
          onChanged: (_) => setState(() => _confirmError = null),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Row(
            spacing: 8,
            children: [
              Icon(
                Feather.check,
                size: 18,
                color: longEnough ? AppColors.green : AppColors.textMuted,
              ),
              AppText(
                'Minimal $minPasswordLength karakter',
                variant: AppTextVariant.caption,
                color: longEnough ? AppColors.green : AppColors.textSecondary,
              ),
            ],
          ),
        ),
        if (_teacher) const _TeacherNote() else _buildTerms(),
        if (_agreedError != null) FieldError(_agreedError!),
        PrimaryButton(
          title: _checking ? 'Memeriksa…' : 'Next',
          onPressed: _checking ? null : _submit,
        ),
        AuthFooter(
          question: 'Sudah punya akun?',
          action: 'Masuk di sini',
          onTap: () => context.go('/login'),
        ),
      ],
    );
  }

  Widget _buildTerms() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Tappable(
          label: 'Setujui Syarat & Ketentuan dan Kebijakan Privasi',
          checked: _agreed,
          onTap: _toggleAgreed,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 12, 12),
            child: CheckMark(checked: _agreed),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: LinkText(
              style: AppFonts.body(14, height: 21, color: AppColors.textSecondary),
              linkStyle: AppFonts.bodyBold(14, height: 21, color: AppColors.red),
              parts: [
                (text: 'Saya menyetujui ', link: false, onTap: _toggleAgreed),
                (text: 'Syarat & Ketentuan', link: true, onTap: () => context.push('/legal/terms')),
                (text: ' dan ', link: false, onTap: _toggleAgreed),
                (
                  text: 'Kebijakan Privasi',
                  link: true,
                  onTap: () => context.push('/legal/privacy'),
                ),
                (text: ' Dubidu', link: false, onTap: _toggleAgreed),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TeacherNote extends StatelessWidget {
  const _TeacherNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          const Icon(Feather.fileText, size: 18, color: AppColors.primary),
          Expanded(
            child: AppText(
              'Di langkah berikutnya kamu akan membaca dan menyetujui Syarat & Ketentuan '
              'Shadow Teacher sebelum mengisi data pendaftaran.',
              style: AppFonts.body(14, height: 21, color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.lg);
    return Tappable(
      selected: selected,
      onTap: onTap,
      borderRadius: radius,
      child: Stack(
        clipBehavior: Clip.none,
        fit: StackFit.passthrough,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 18),
            decoration: BoxDecoration(
              color: selected ? AppColors.primarySoft : Colors.white,
              borderRadius: radius,
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.border,
                width: 1.5,
              ),
              boxShadow: AppShadow.soft,
            ),
            child: Column(
              spacing: 10,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: selected ? Colors.white : AppColors.inputBackground,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    icon,
                    size: 24,
                    color: selected ? AppColors.primary : AppColors.textSecondary,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AppText(
                    label,
                    style: AppFonts.body(
                      16,
                      height: 22,
                      color: selected ? AppColors.primaryDark : AppColors.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (selected)
            Positioned(
              top: -8,
              right: -6,
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(Feather.check, size: 14, color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}
