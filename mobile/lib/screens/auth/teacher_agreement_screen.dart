import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/registration.dart';
import '../../services/auth_service.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_text.dart';
import '../../widgets/form_screen.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/tappable.dart';
import 'submit_registration.dart';
import 'teacher_terms_screen.dart';

const _agreements = [
  (
    title: 'Kode etik pendamping',
    text: 'Saya akan mendampingi anak dengan sabar, tanpa kekerasan fisik maupun verbal, dan menghormati keluarga.',
  ),
  (
    title: 'Kerahasiaan data anak',
    text: 'Saya menjaga kerahasiaan kondisi, foto, dan laporan anak, serta tidak membagikannya di luar Dubidu.',
  ),
  (
    title: 'Verifikasi latar belakang',
    text: 'Saya bersedia diverifikasi (dokumen, referensi, dan wawancara singkat) oleh tim Dubidu.',
  ),
  (
    title: 'Siap ditindak bila melanggar',
    text: 'Saya memahami Dubidu dan lembaga tempat pendampingan berhak memberi peringatan dan mencabut penugasan saya bila terbukti melanggar.',
  ),
  (
    title: 'Laporan sesi rutin',
    text: 'Saya akan mengisi laporan harian setiap selesai sesi agar orang tua bisa memantau perkembangan.',
  ),
];

const _nextSteps = ['Data terkirim', 'Verifikasi dokumen', 'Wawancara singkat', 'Akun aktif'];

/// Langkah terakhir shadow teacher: persetujuan, lalu pendaftaran dikirim untuk diverifikasi.
class TeacherAgreementScreen extends ConsumerStatefulWidget {
  const TeacherAgreementScreen({super.key});

  @override
  ConsumerState<TeacherAgreementScreen> createState() => _TeacherAgreementScreenState();
}

class _TeacherAgreementScreenState extends ConsumerState<TeacherAgreementScreen> {
  final Set<int> _checked = {};
  bool _sending = false;
  bool _sent = false;

  bool get _all => _checked.length == _agreements.length;

  Future<void> _submit() async {
    final form = ref.read(registrationProvider);
    setState(() => _sending = true);
    try {
      await ref.read(authProvider).registerTeacher(form);
      if (mounted) setState(() => _sent = true);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _sending = false);
      await handleRegistrationError(context, form, error, 'Pendaftaran belum terkirim');
    }
  }

  void _toLogin() {
    ref.invalidate(registrationProvider);
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) => _sent ? _buildSent() : _buildForm();

  Widget _buildForm() {
    return FormScreen(
      title: 'Persetujuan Pendamping',
      subtitle: 'Langkah terakhir! Baca dan setujui komitmen sebagai shadow teacher Dubidu.',
      step: const (4, 4),
      children: [
        for (final (index, agreement) in _agreements.indexed)
          AgreementCard(
            checked: _checked.contains(index),
            onTap: () => setState(() {
              if (!_checked.remove(index)) _checked.add(index);
            }),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                AppText(agreement.title, style: AppFonts.bodyBold(15, height: 22)),
                AppText(agreement.text, variant: AppTextVariant.caption),
              ],
            ),
          ),
        Center(
          child: Tappable(
            onTap: () => setState(() {
              _all
                  ? _checked.clear()
                  : _checked.addAll([for (var i = 0; i < _agreements.length; i++) i]);
            }),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: AppText(
                _all ? 'Batalkan semua' : 'Setujui semua',
                variant: AppTextVariant.link,
              ),
            ),
          ),
        ),
        PrimaryButton(
          title: _sending ? 'Mengirim pendaftaran…' : 'Kirim Pendaftaran',
          icon: Feather.send,
          onPressed: _all && !_sending ? _submit : null,
        ),
        const SecureNote(),
      ],
    );
  }

  Widget _buildSent() {
    // kembali ke formulir tidak boleh, supaya pendaftaran tidak terkirim dua kali
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _toLogin();
      },
      child: FormScreen(
        key: const ValueKey('sent'),
        title: 'Pendaftaran terkirim!',
        showBack: false,
        children: [
          Image.asset('assets/images/mascot/wait.png', height: 160),
          const AppText(
            'Terima kasih sudah mendaftar jadi shadow teacher. Tim Dubidu akan memverifikasi data '
            'kamu dalam 1-3 hari kerja. Sambil menunggu, kamu sudah bisa masuk dan melengkapi '
            'profil.',
            textAlign: TextAlign.center,
            color: AppColors.textSecondary,
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              boxShadow: AppShadow.soft,
            ),
            child: Column(
              spacing: 12,
              children: [
                for (final (index, step) in _nextSteps.indexed)
                  Row(
                    spacing: 10,
                    children: [
                      CircleAvatar(
                        radius: 12,
                        backgroundColor: index == 0 ? AppColors.green : AppColors.inputBackground,
                        child: index == 0
                            ? const Icon(Feather.check, size: 12, color: Colors.white)
                            : AppText(
                                '${index + 1}',
                                style: AppFonts.bodyBold(12, color: AppColors.textSecondary),
                              ),
                      ),
                      Expanded(
                        child: AppText(
                          step,
                          style: AppFonts.bodyBold(
                            14,
                            color: index == 0 ? AppColors.green : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          PrimaryButton(title: 'Kembali ke Login', onPressed: _toLogin),
        ],
      ),
    );
  }
}
