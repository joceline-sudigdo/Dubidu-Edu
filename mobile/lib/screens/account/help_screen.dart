import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/faqs.dart';
import '../../models/tone.dart';
import '../../services/api_client.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/search_field.dart';
import '../../widgets/tappable.dart';

const _supportEmail = 'dubidu.ed@gmail.com';

/// Pertanyaan yang diterbitkan dari web admin.
final _faqsProvider = FutureProvider.autoDispose<List<Faq>>(retry: (_, _) => null, (ref) async {
  final data = await ref.watch(apiProvider).get('/content/faqs');
  return [
    for (final faq in data['value'] as List)
      (question: faq['question'] as String, answer: faq['answer'] as String),
  ];
});

/// Diganti di pengujian.
final openUrlProvider = Provider<Future<bool> Function(Uri uri)>((ref) => launchUrl);

class HelpScreen extends ConsumerStatefulWidget {
  const HelpScreen({super.key});

  @override
  ConsumerState<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends ConsumerState<HelpScreen> {
  final _query = TextEditingController();

  /// Pertanyaan yang jawabannya terbuka. `null` = yang pertama, kosong = tidak ada.
  String? _open;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _sendEmail() async {
    var opened = false;
    try {
      opened = await ref.read(openUrlProvider)(Uri(scheme: 'mailto', path: _supportEmail));
    } catch (_) {
      // ditangani di bawah
    }
    if (!opened && mounted) {
      await showAlert(
        context,
        'Aplikasi email tidak ditemukan',
        'Kirim pertanyaanmu ke $_supportEmail.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final latest = ref.watch(_faqsProvider).value ?? const [];
    final faqs = latest.isEmpty ? bundledFaqs : latest;
    final query = _query.text.trim().toLowerCase();
    final shown = [
      for (final faq in faqs)
        if ('${faq.question} ${faq.answer}'.toLowerCase().contains(query)) faq,
    ];
    final open = _open ?? faqs.first.question;
    return AppScreen(
      header: const ScreenHeader(title: 'Pusat Bantuan'),
      children: [
        ClayCard.tone(
          Tone.blue,
          child: Row(
            spacing: 8,
            children: [
              Image.asset('assets/images/mascot/wait.png', width: 110, height: 80),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText('Ada yang bisa Doobie bantu?', style: AppFonts.heading(17, height: 24)),
                    const AppText(
                      'Cari jawaban cepat atau hubungi tim Dubidu.',
                      variant: AppTextVariant.caption,
                      color: AppColors.text,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SearchField(
          controller: _query,
          hint: 'Cari pertanyaan...',
          onChanged: () => setState(() {}),
        ),
        const SectionHeader('Pertanyaan Populer'),
        for (final faq in shown)
          _FaqCard(
            faq,
            expanded: faq.question == open,
            onTap: () => setState(() => _open = faq.question == open ? '' : faq.question),
          ),
        if (shown.isEmpty)
          const AppText(
            'Belum ada jawaban untuk pencarian ini.',
            variant: AppTextVariant.caption,
            textAlign: TextAlign.center,
          ),
        const SectionHeader('Masih butuh bantuan?'),
        PrimaryButton(
          title: 'Kirim Email ke Tim Dubidu',
          leading: const Icon(Feather.mail, size: 18, color: Colors.white),
          onPressed: _sendEmail,
        ),
        SoftButton(
          title: 'Tanya Doobie',
          icon: Feather.messageCircle,
          color: AppColors.primary,
          onTap: () => context.push('/doobie'),
        ),
      ],
    );
  }
}

class _FaqCard extends StatelessWidget {
  const _FaqCard(this.faq, {required this.expanded, required this.onTap});

  final Faq faq;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ClayCard(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: AnimatedSize(
      duration: const Duration(milliseconds: 200),
      alignment: Alignment.topCenter,
      curve: Curves.easeOutCubic,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Tappable(
            expanded: expanded,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Row(
                spacing: 10,
                children: [
                  Expanded(child: AppText(faq.question, style: AppFonts.bodyBold(15, height: 21))),
                  Icon(
                    expanded ? Feather.chevronUp : Feather.chevronDown,
                    size: 20,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: AppText(faq.answer, color: AppColors.textSecondary),
            ),
        ],
      ),
    ),
  );
}
