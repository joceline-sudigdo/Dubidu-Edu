import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/legal.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_text.dart';
import '../../widgets/form_screen.dart';
import '../../widgets/link_text.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/tappable.dart';
import '../legal/legal_screen.dart';

/// Wajib sebelum shadow teacher mengisi data: baca sampai akhir → setujui → lanjut.
class TeacherTermsScreen extends StatefulWidget {
  const TeacherTermsScreen({super.key});

  @override
  State<TeacherTermsScreen> createState() => _TeacherTermsScreenState();
}

class _TeacherTermsScreenState extends State<TeacherTermsScreen> {
  bool _readAll = false;
  bool _agreed = false;

  @override
  Widget build(BuildContext context) {
    void nothing() {}

    return FormScreen(
      title: teacherTermsDoc.title,
      subtitle: teacherTermsDoc.intro,
      onReachEnd: () => setState(() => _readAll = true),
      children: [
        AppText(teacherTermsDoc.updated, variant: AppTextVariant.caption),
        // larangan dan hak pemberhentian disorot supaya tidak terlewat
        const LegalSections(doc: teacherTermsDoc, important: {1, 2}),
        LinkText(
          textAlign: TextAlign.center,
          style: AppFonts.body(13, height: 18, color: AppColors.textSecondary),
          linkStyle: AppFonts.bodyBold(13, height: 18, color: AppColors.primary),
          parts: [
            (text: 'Ketentuan umum berlaku juga: ', link: false, onTap: nothing),
            (text: 'Syarat & Ketentuan', link: true, onTap: () => context.push('/legal/terms')),
            (text: ' dan ', link: false, onTap: nothing),
            (text: 'Kebijakan Privasi', link: true, onTap: () => context.push('/legal/privacy')),
            (text: ' Dubidu.', link: false, onTap: nothing),
          ],
        ),
        if (_readAll)
          AgreementCard(
            checked: _agreed,
            onTap: () => setState(() => _agreed = !_agreed),
            child: AppText(
              'Saya sudah membaca dan menyetujui Syarat & Ketentuan Shadow Teacher, termasuk hak '
              'Dubidu dan lembaga untuk memberi peringatan dan mencabut penugasan bila saya '
              'terbukti melanggar.',
              style: AppFonts.body(14, height: 21),
            ),
          )
        else
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 6,
            children: [
              Icon(Feather.chevronsDown, size: 16, color: AppColors.primary),
              Flexible(
                child: AppText(
                  'Gulir sampai akhir untuk melanjutkan',
                  variant: AppTextVariant.caption,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        PrimaryButton(
          title: 'Setuju & Lanjut Daftar',
          icon: Feather.arrowRight,
          onPressed: _readAll && _agreed
              ? () => context.push('/parent/identity?role=teacher')
              : null,
        ),
      ],
    );
  }
}

/// Kartu persetujuan dengan kotak centang.
class AgreementCard extends StatelessWidget {
  const AgreementCard({super.key, required this.checked, required this.onTap, required this.child});

  final bool checked;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.lg);
    return Tappable(
      checked: checked,
      onTap: onTap,
      borderRadius: radius,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: checked ? AppColors.primarySoft : Colors.white,
          borderRadius: radius,
          border: Border.all(color: checked ? AppColors.primary : AppColors.border, width: 1.5),
          boxShadow: AppShadow.soft,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            CheckMark(checked: checked),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}
