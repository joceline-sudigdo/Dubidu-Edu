import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/my_psychologist.dart';
import '../../models/tone.dart';
import '../../services/consult_sessions.dart';
import '../../services/my_psychologist.dart';
import '../../services/session.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/icon_button.dart';
import '../../widgets/menu_card.dart';
import '../../widgets/pill.dart';
import '../account/edit_account.dart';
import '../account/profile_parts.dart';

const _menu = [
  ('Postingan Tersimpan', Feather.bookmark, '/tersimpan'),
  ('Pengaturan Akun', Feather.settings, '/pengaturan'),
  ('Rekening & Pencairan', Feather.creditCard, '/pencairan'),
  ('Pusat Bantuan', Feather.helpCircle, '/bantuan'),
];

/// Profil psikolog sendiri, yang juga dilihat orang tua saat memesan.
class PsychologistProfileScreen extends ConsumerStatefulWidget {
  const PsychologistProfileScreen({super.key});

  @override
  ConsumerState<PsychologistProfileScreen> createState() => _PsychologistProfileScreenState();
}

class _PsychologistProfileScreenState extends ConsumerState<PsychologistProfileScreen> {
  // batas server
  static const _maxAbout = 1000;
  static const _maxTags = 10;
  static const _maxTagLength = 40;

  bool _uploading = false;

  MyPsychologistNotifier get _me => ref.read(myPsychologistProvider.notifier);

  Future<void> _changePhoto() => editPhoto(
    context,
    ref,
    onUploading: (uploading) {
      if (mounted) setState(() => _uploading = uploading);
    },
  );

  Future<void> _editAbout(MyPsychologist me) async {
    final value = await showPrompt(
      context,
      title: 'Tentang saya',
      label: 'Cerita singkatmu',
      initial: me.about,
      placeholder: 'Contoh: saya mendampingi keluarga anak berkebutuhan khusus sejak 2018.',
      multiline: true,
      maxLength: _maxAbout,
      validate: (value) => value.trim().length < 10 ? 'Tentang saya minimal 10 karakter.' : null,
    );
    if (value != null) await _save(() => _me.saveAbout(value), 'Tentang saya');
  }

  static List<String> _splitTags(String value) => {
    for (final part in value.split(','))
      if (part.trim().isNotEmpty) part.trim(),
  }.toList();

  Future<void> _editSpecializations(MyPsychologist me) async {
    final value = await showPrompt(
      context,
      title: 'Ubah spesialisasi',
      label: 'Spesialisasi',
      message: 'Pisahkan dengan koma.',
      initial: me.specializations.join(', '),
      placeholder: 'Contoh: ADHD, Regulasi Emosi',
      multiline: true,
      validate: (value) {
        final tags = _splitTags(value);
        if (tags.isEmpty) return 'Tulis minimal satu spesialisasi.';
        if (tags.length > _maxTags) return 'Maksimal $_maxTags spesialisasi.';
        return tags.any((tag) => tag.length > _maxTagLength)
            ? 'Tiap spesialisasi maksimal $_maxTagLength karakter.'
            : null;
      },
    );
    if (value != null) {
      await _save(() => _me.saveSpecializations(_splitTags(value)), 'Spesialisasi');
    }
  }

  Future<void> _save(Future<void> Function() action, String name) async {
    if (!mounted) return;
    await saveChange(
      context,
      action,
      done: '$name tersimpan',
      detail: 'Orang tua langsung melihat perubahan ini di profilmu.',
      failed: '$name belum tersimpan',
    );
  }

  @override
  Widget build(BuildContext context) {
    final header = ScreenHeader(
      title: 'Profil',
      right: CircleIconButton(
        icon: Feather.settings,
        label: 'Pengaturan',
        onTap: () => context.push('/pengaturan'),
      ),
    );
    final async = ref.watch(myPsychologistProvider);
    final session = ref.watch(sessionProvider);
    final me = async.value;
    if (me == null || session == null) {
      return AppScreen(
        header: header,
        children: [
          LoadState(
            error: async.isLoading ? null : async.error,
            onRetry: () => ref.invalidate(myPsychologistProvider),
          ),
        ],
      );
    }

    final sessions = ref.watch(consultSessionsProvider).value;
    return AppScreen(
      header: header,
      children: [
        ClayCard.tone(
          Tone.blue,
          padding: const EdgeInsets.all(20),
          child: Column(
            spacing: 6,
            children: [
              ProfilePhoto(session, uploading: _uploading, onChange: _changePhoto),
              const SizedBox(height: 2),
              AppText(
                withoutTitle(me.name),
                textAlign: TextAlign.center,
                style: AppFonts.heading(24, height: 32, color: AppColors.primaryDark),
              ),
              AppText(me.title, textAlign: TextAlign.center),
              const SizedBox(height: 2),
              const Pill(
                'Psikolog Mitra Dubidu',
                tone: Tone.blue,
                solid: true,
                icon: Mci.checkDecagram,
              ),
            ],
          ),
        ),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              for (final (value, label) in [
                (
                  me.reviewCount == 0 ? '-' : me.rating.toStringAsFixed(1),
                  me.reviewCount == 0 ? 'Belum ada ulasan' : '${me.reviewCount} ulasan',
                ),
                (
                  sessions == null ? '-' : '${sessionsInMonth(sessions, clock.now())}',
                  'Konsultasi bulan ini',
                ),
                ('${me.experienceYears} tahun', 'Pengalaman'),
              ])
                Expanded(
                  child: ProfileStat(value: value, label: label),
                ),
            ],
          ),
        ),
        SectionHeader('Tentang Saya', right: HeaderLink('Edit', onTap: () => _editAbout(me))),
        ClayCard(
          child: AppText(
            me.about.isEmpty
                ? 'Ceritakan pengalaman dan pendekatanmu supaya orang tua mengenalmu.'
                : me.about,
            color: me.about.isEmpty ? AppColors.textSecondary : null,
          ),
        ),
        SectionHeader(
          'Spesialisasi',
          right: HeaderLink('Edit', onTap: () => _editSpecializations(me)),
        ),
        if (me.specializations.isEmpty)
          const AppText('Belum ada spesialisasi.', variant: AppTextVariant.caption)
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in me.specializations) Pill(item, tone: Tone.blue, large: true),
            ],
          ),
        const SectionHeader('Tarif & Praktik'),
        MenuCard(
          children: [
            InfoRow(icon: Mci.cash, label: 'Tarif', value: '${formatRupiah(me.price)}/sesi'),
            InfoRow(icon: Feather.clock, label: 'Lama sesi', value: '${me.minutes} menit'),
            if (me.place case final place?)
              InfoRow(icon: Feather.mapPin, label: 'Tempat', value: place),
          ],
        ),
        MenuCard(
          children: [
            for (final (label, icon, path) in _menu)
              MenuRow(icon: icon, label: label, onTap: () => context.push(path)),
          ],
        ),
        const AppText(
          'Tarif dan data profesi dikelola tim Dubidu. Hubungi Pusat Bantuan untuk perubahan.',
          variant: AppTextVariant.caption,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
