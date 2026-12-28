import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/legal.dart';
import '../../services/api_client.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/clay_card.dart';

enum LegalType { terms, privacy, teacher }

/// Versi terbaru dari web admin; isi bawaan dipakai selama belum terambil.
final _latestProvider = FutureProvider.autoDispose.family<LegalDoc, LegalType>(
  retry: (_, _) => null,
  (ref, type) async {
    final fallback = _bundled(type);
    if (type == LegalType.teacher) return fallback;
    final row = await ref.watch(apiProvider).get('/content/legal.${type.name}');
    final value = row['value'];
    final updatedAt = DateTime.tryParse(row['updatedAt'] as String? ?? '')?.toLocal();
    return LegalDoc(
      title: value['title'] as String,
      updated: updatedAt == null
          ? fallback.updated
          : 'Terakhir diperbarui ${updatedAt.day} ${_months[updatedAt.month - 1]} ${updatedAt.year}',
      sections: [
        for (final section in value['sections'] as List)
          (heading: section['h'] as String, body: section['p'] as String),
      ],
    );
  },
);

LegalDoc _bundled(LegalType type) => switch (type) {
  LegalType.terms => termsDoc,
  LegalType.privacy => privacyDoc,
  LegalType.teacher => teacherTermsDoc,
};

const _months = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

class LegalScreen extends ConsumerWidget {
  const LegalScreen({super.key, required this.type});

  final LegalType type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final doc = ref.watch(_latestProvider(type)).value ?? _bundled(type);
    return AppScreen(
      header: ScreenHeader(title: doc.title),
      children: [
        AppText(doc.updated, variant: AppTextVariant.caption),
        LegalSections(doc: doc),
        const AppText(
          'Ada pertanyaan? Hubungi bantuan@dubidu.id',
          variant: AppTextVariant.caption,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// Isi dokumen dalam satu kartu. Bagian [important] diberi tanda merah.
class LegalSections extends StatelessWidget {
  const LegalSections({super.key, required this.doc, this.important = const {}});

  final LegalDoc doc;
  final Set<int> important;

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, section) in doc.sections.indexed) ...[
            if (index > 0) const Divider(color: AppColors.border, height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  Row(
                    spacing: 6,
                    children: [
                      if (important.contains(index))
                        const Icon(Feather.alertTriangle, size: 16, color: AppColors.red),
                      Flexible(
                        child: AppText(
                          section.heading,
                          style: AppFonts.headingSemiBold(
                            15,
                            height: 22,
                            color: important.contains(index) ? AppColors.red : AppColors.text,
                          ),
                        ),
                      ),
                    ],
                  ),
                  AppText(
                    section.body,
                    style: AppFonts.body(14, height: 22, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
