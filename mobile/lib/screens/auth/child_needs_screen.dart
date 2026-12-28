import 'package:cross_file/cross_file.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/registration.dart';
import '../../router/role_tabs.dart';
import '../../services/api_errors.dart';
import '../../services/auth_service.dart';
import '../../services/parent_home.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_text.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/form_screen.dart';
import '../../widgets/need_picker.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/tappable.dart';
import '../../widgets/upload_box.dart';
import 'submit_registration.dart';

/// Kondisi anak, langkah terakhir: akun dibuat, atau anak baru disimpan.
class ChildNeedsScreen extends ConsumerStatefulWidget {
  const ChildNeedsScreen({super.key, this.adding = false});

  /// Menambah anak dari dalam aplikasi.
  final bool adding;

  @override
  ConsumerState<ChildNeedsScreen> createState() => _ChildNeedsScreenState();
}

class _ChildNeedsScreenState extends ConsumerState<ChildNeedsScreen> {
  late final Registration _form = ref.read(registrationProvider);
  late final Set<String> _conditions = {..._form.child.conditions};
  late XFile? _record = _form.child.medicalRecord;

  /// Orang tua yang belum tahu kondisi anak: setelah akun jadi langsung ke pilihan psikolog.
  bool _consult = false;
  bool _saving = false;
  String? _error;

  Future<void> _finish() async {
    if (_conditions.isEmpty && !_consult) {
      setState(
        () => _error =
            'Pilih minimal satu kondisi anak, atau pilih "Konsultasi ke Psikolog" bila belum tahu.',
      );
      return;
    }
    setState(() => _saving = true);
    _form.child
      ..conditions = {..._conditions}
      ..medicalRecord = _record;
    if (widget.adding) return _addChild();
    try {
      await ref.read(authProvider).registerParent(_form);
      if (!mounted) return;
      ref.invalidate(registrationProvider);
      final router = GoRouter.of(context)..go(RoleTabs.parent.home);
      if (_consult) await router.push('/konsultasi');
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      await handleRegistrationError(context, _form, error, 'Pendaftaran belum berhasil');
    }
  }

  Future<void> _addChild() async {
    try {
      final child = await ref.read(parentHomeProvider.notifier).addChild(_form.child);
      if (!mounted) return;
      ref.invalidate(registrationProvider);
      final navigator = Navigator.of(context)
        ..pop()
        ..pop();
      await showAlert(
        navigator.context,
        'Profil anak dibuat',
        '${child.name} sudah ditambahkan. Yuk, cari shadow teacher yang cocok untuknya!',
        kind: AlertKind.success,
      );
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      await showAlert(context, 'Profil anak belum tersimpan', errorMessage(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormScreen(
      title: 'Kebutuhan Anak',
      subtitle: 'Bantu kami memahami kondisi anak agar matching lebih akurat dan terarah.',
      step: widget.adding ? const (2, 2) : const (3, 3),
      children: [
        FormGroup(
          label: 'Kondisi Anak',
          hint: '(bisa pilih lebih dari satu)',
          error: _error,
          children: [
            NeedPicker(
              selected: _conditions,
              onToggle: (option) => setState(() {
                if (!_conditions.remove(option)) _conditions.add(option);
                _error = null;
              }),
            ),
          ],
        ),
        FormGroup(
          label: 'Belum tahu kondisi pasti anak kamu?',
          hint: '(opsional)',
          children: [
            if (widget.adding)
              PrimaryButton(
                title: 'Konsultasi ke Psikolog',
                leading: const Icon(Feather.heart, size: 20, color: Colors.white),
                color: AppColors.red,
                onPressed: () => context.push('/konsultasi'),
              )
            else
              _buildConsult(),
          ],
        ),
        FormGroup(
          label: 'Rekam Medis',
          hint: '(opsional)',
          children: [
            UploadBox(
              title: 'Ketuk untuk unggah rekam medis',
              icon: Feather.uploadCloud,
              document: true,
              file: _record,
              onChanged: (file) => setState(() => _record = file),
            ),
          ],
        ),
        PrimaryButton(
          title: _saving
              ? 'Menyimpan…'
              : _consult
              ? 'Selesai & Pilih Psikolog'
              : 'Selesai',
          icon: Feather.checkCircle,
          onPressed: _saving ? null : _finish,
        ),
        const SecureNote(),
      ],
    );
  }

  Widget _buildConsult() {
    return Tappable(
      checked: _consult,
      onTap: () => setState(() {
        _consult = !_consult;
        _error = null;
      }),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _consult ? AppColors.redSoft : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _consult ? AppColors.red : AppColors.redSoft, width: 1.5),
        ),
        child: Row(
          spacing: 12,
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: _consult ? Colors.white : AppColors.redSoft,
              child: Icon(_consult ? Mci.heart : Mci.heartOutline, size: 20, color: AppColors.red),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText('Konsultasi ke Psikolog', style: AppFonts.bodyBold(15, height: 22)),
                  AppText(
                    _consult
                        ? 'Setelah akun dibuat, kamu langsung diarahkan untuk memilih psikolog.'
                        : 'Ketuk bila ingin konsultasi dulu. Kondisi anak boleh dikosongkan.',
                    variant: AppTextVariant.caption,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
