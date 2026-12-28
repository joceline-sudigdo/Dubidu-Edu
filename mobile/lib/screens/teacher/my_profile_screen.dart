import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/needs.dart';
import '../../models/my_teacher.dart';
import '../../models/skill.dart';
import '../../models/tone.dart';
import '../../services/my_teacher.dart';
import '../../services/session.dart';
import '../../services/validation.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/app_text.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/icon_button.dart';
import '../../widgets/menu_card.dart';
import '../../widgets/need_picker.dart';
import '../../widgets/pill.dart';
import '../../widgets/points_card.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/review_card.dart';
import '../../widgets/tappable.dart';
import '../account/edit_account.dart';
import '../account/profile_parts.dart';

const _menu = [
  ('Dubidu Plus', Mci.crown, '/plus'),
  ('Postingan Tersimpan', Feather.bookmark, '/tersimpan'),
  ('Pengaturan Akun', Feather.settings, '/pengaturan'),
  ('Rekening Pencairan', Feather.creditCard, '/metode-pembayaran'),
  ('Riwayat Transaksi', Feather.fileText, '/riwayat-transaksi'),
  ('Pusat Bantuan', Feather.helpCircle, '/bantuan'),
];

/// Profil shadow teacher sendiri, yang juga dilihat orang tua.
class MyProfileScreen extends ConsumerStatefulWidget {
  const MyProfileScreen({super.key});

  @override
  ConsumerState<MyProfileScreen> createState() => _MyProfileScreenState();
}

class _MyProfileScreenState extends ConsumerState<MyProfileScreen> {
  static const _maxReviews = 2;

  bool _uploading = false;

  MyTeacherNotifier get _me => ref.read(myTeacherProvider.notifier);

  Future<void> _changePhoto() => editPhoto(
    context,
    ref,
    onUploading: (uploading) {
      if (mounted) setState(() => _uploading = uploading);
    },
  );

  Future<void> _editHeadline(MyTeacher me) async {
    final value = await showPrompt(
      context,
      title: 'Ubah judul profil',
      label: 'Judul profil',
      initial: me.headline,
      placeholder: 'Contoh: Spesialis ADHD & Speech Delay',
      maxLength: 80,
      validate: (value) => requiredError(value, 'Judul profil', min: 3),
    );
    if (value != null) await _save(() => _me.saveHeadline(value), 'Judul profil');
  }

  Future<void> _editAbout(MyTeacher me) async {
    final value = await showPrompt(
      context,
      title: 'Tentang saya',
      label: 'Cerita singkatmu',
      initial: me.about,
      placeholder: 'Contoh: saya mendampingi anak dengan ADHD sejak 2021.',
      multiline: true,
      maxLength: 2000,
      validate: (value) => requiredError(value, 'Tentang saya', min: 10),
    );
    if (value != null) await _save(() => _me.saveAbout(value), 'Tentang saya');
  }

  Future<void> _editPrice(MyTeacher me) async {
    final value = await showPrompt(
      context,
      title: 'Ubah tarif',
      label: 'Tarif per jam (Rp)',
      initial: '${me.price}',
      keyboardType: TextInputType.number,
      validate: (value) => (int.tryParse(value.replaceAll('.', '')) ?? 0) < _minPrice
          ? 'Tulis angkanya saja, minimal ${formatRupiah(_minPrice)}.'
          : null,
    );
    if (value != null) {
      await _save(() => _me.savePrice(int.parse(value.replaceAll('.', ''))), 'Tarif');
    }
  }

  static const _minPrice = 10000;

  Future<void> _editAvailability(MyTeacher me) async {
    final value = await showPrompt(
      context,
      title: 'Ubah ketersediaan',
      label: 'Ketersediaan',
      initial: me.availability ?? '',
      placeholder: 'Contoh: Senin–Jumat, 08.00–15.00',
      maxLength: 120,
      validate: (value) => requiredError(value, 'Ketersediaan', min: 3),
    );
    if (value != null) await _save(() => _me.saveAvailability(value), 'Ketersediaan');
  }

  Future<void> _editSpecializations(MyTeacher me) async {
    final labels = await showAppSheet<Set<String>>(
      context,
      (context) => _SpecializationSheet({for (final item in me.specializations) item.label}),
    );
    if (labels != null) await _save(() => _me.saveSpecializations(labels), 'Spesialisasi');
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
    final async = ref.watch(myTeacherProvider);
    final session = ref.watch(sessionProvider);
    final me = async.value;
    if (me == null || session == null) {
      return AppScreen(
        header: header,
        children: [
          LoadState(
            error: async.isLoading ? null : async.error,
            onRetry: () => ref.invalidate(myTeacherProvider),
          ),
        ],
      );
    }

    return AppScreen(
      header: header,
      children: [
        _Hero(
          me,
          session: session,
          uploading: _uploading,
          onChangePhoto: _changePhoto,
          onEditHeadline: () => _editHeadline(me),
        ),
        const PointsCard(),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              for (final (value, label) in [
                ('${me.sessionsDone}', 'Sesi Selesai'),
                ('${monthName(me.joined).substring(0, 3)} ${me.joined.year}', 'Bergabung Sejak'),
                (me.responseRate == null ? '-' : '${me.responseRate}%', 'Tingkat Respons'),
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
                ? 'Ceritakan pengalaman dan caramu mendampingi anak supaya orang tua mengenalmu.'
                : me.about,
            color: me.about.isEmpty ? AppColors.textSecondary : null,
          ),
        ),
        SectionHeader(
          'Spesialisasi',
          right: HeaderLink('Edit', onTap: () => _editSpecializations(me)),
        ),
        if (me.specializations.isEmpty)
          const AppText('Belum ada spesialisasi yang dipilih.', variant: AppTextVariant.caption)
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in me.specializations) Pill(item.label, tone: item.tone, large: true),
            ],
          ),
        const SectionHeader('Level Keahlian'),
        // isian dimulai lagi dari nilai tersimpan setiap kali berubah di server
        SkillEditor(me.skills, key: ValueKey(me.skills.values.join(','))),
        const SectionHeader('Harga & Ketersediaan'),
        MenuCard(
          children: [
            InfoRow(
              icon: Mci.cash,
              label: 'Tarif',
              value: '${formatRupiah(me.price)}/jam',
              onTap: () => _editPrice(me),
            ),
            InfoRow(
              icon: Feather.calendar,
              label: 'Tersedia',
              value: me.availability ?? 'Belum diisi',
              onTap: () => _editAvailability(me),
            ),
          ],
        ),
        const SectionHeader('Ulasan dari Orang Tua'),
        if (me.reviews.isEmpty)
          const AppText('Belum ada ulasan.', variant: AppTextVariant.caption)
        else ...[
          for (final review in me.reviews.take(_maxReviews)) ReviewCard(review),
          SoftButton(
            title: 'Lihat Semua (${me.reviewCount})',
            color: AppColors.primary,
            onTap: () => context.push('/teacher/ulasan'),
          ),
        ],
        MenuCard(
          children: [
            for (final (label, icon, path) in _menu)
              MenuRow(icon: icon, label: label, onTap: () => context.push(path)),
          ],
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero(
    this.me, {
    required this.session,
    required this.uploading,
    required this.onChangePhoto,
    required this.onEditHeadline,
  });

  final MyTeacher me;
  final Session session;
  final bool uploading;
  final VoidCallback onChangePhoto;
  final VoidCallback onEditHeadline;

  @override
  Widget build(BuildContext context) => ClayCard.tone(
    Tone.blue,
    padding: const EdgeInsets.all(20),
    child: Column(
      spacing: 6,
      children: [
        ProfilePhoto(session, uploading: uploading, onChange: onChangePhoto),
        const SizedBox(height: 2),
        AppText(
          withoutTitle(me.name),
          textAlign: TextAlign.center,
          style: AppFonts.heading(24, height: 32, color: AppColors.primaryDark),
        ),
        Tappable(
          onTap: onEditHeadline,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Flexible(child: AppText(me.headline, textAlign: TextAlign.center)),
                const Icon(
                  Feather.edit2,
                  size: 14,
                  color: AppColors.primary,
                  semanticLabel: 'Ubah judul profil',
                ),
              ],
            ),
          ),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 6,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                const Icon(Mci.star, size: 18, color: AppColors.yellow),
                if (me.reviewCount > 0) ...[
                  AppText(me.ratingText, style: AppFonts.bodyBold(15)),
                  AppText('(${me.reviewCount} ulasan)', variant: AppTextVariant.caption),
                ] else
                  const AppText('Belum ada ulasan', variant: AppTextVariant.caption),
              ],
            ),
            if (me.verified)
              const Pill('Terverifikasi', tone: Tone.green, icon: Feather.checkCircle)
            else
              const Pill('Menunggu verifikasi', tone: Tone.yellow, icon: Feather.clock),
          ],
        ),
      ],
    ),
  );
}

class _SpecializationSheet extends StatefulWidget {
  const _SpecializationSheet(this.initial);

  final Set<String> initial;

  @override
  State<_SpecializationSheet> createState() => _SpecializationSheetState();
}

class _SpecializationSheetState extends State<_SpecializationSheet> {
  late final _selected = {
    // pilihan yang tidak lagi ditawarkan tidak ikut disimpan
    for (final group in needGroups) ...group.options.where(widget.initial.contains),
  };

  @override
  Widget build(BuildContext context) => AppSheet(
    title: 'Spesialisasi',
    footer: PrimaryButton(
      title: 'Simpan',
      onPressed: _selected.isEmpty ? null : () => Navigator.of(context).pop(_selected),
    ),
    children: [
      const AppText(
        'Pilih kebutuhan anak yang bisa kamu dampingi. Pilihanmu dipakai untuk mencarikan anak yang '
        'cocok.',
        variant: AppTextVariant.caption,
      ),
      NeedPicker(
        selected: _selected,
        onToggle: (label) => setState(() {
          if (!_selected.remove(label)) _selected.add(label);
        }),
      ),
    ],
  );
}

/// Level keahlian tiap bidang, dinaikkan atau diturunkan per 5.
class SkillEditor extends ConsumerStatefulWidget {
  const SkillEditor(this.levels, {super.key});

  final Map<Skill, int> levels;

  @override
  ConsumerState<SkillEditor> createState() => _SkillEditorState();
}

class _SkillEditorState extends ConsumerState<SkillEditor> {
  static const _step = 5;

  late Map<Skill, int> _levels = {...widget.levels};
  bool _saving = false;

  bool get _changed => Skill.values.any((skill) => _levels[skill] != widget.levels[skill]);

  void _change(Skill skill, int delta) =>
      setState(() => _levels = {..._levels, skill: (_levels[skill]! + delta).clamp(0, 100)});

  Future<void> _save() async {
    setState(() => _saving = true);
    // kartu ini diganti begitu nilainya tersimpan
    final root = Navigator.of(context, rootNavigator: true).context;
    await saveChange(
      root,
      () async {
        try {
          await ref.read(myTeacherProvider.notifier).saveSkills(_levels);
        } finally {
          if (mounted) setState(() => _saving = false);
        }
      },
      done: 'Level keahlian tersimpan',
      detail: 'Admin akan mengecek level ini saat verifikasi profilmu.',
      failed: 'Level keahlian belum tersimpan',
    );
  }

  @override
  Widget build(BuildContext context) => ClayCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        const AppText(
          'Isi sejujurnya, dari 0 (belum pernah) sampai 100 (sangat ahli). Level ini menentukan '
          'anak yang direkomendasikan untukmu.',
          variant: AppTextVariant.caption,
        ),
        for (final skill in Skill.values) _buildRow(skill),
        PrimaryButton(
          title: _saving ? 'Menyimpan...' : 'Simpan Level Keahlian',
          onPressed: !_changed || _saving ? null : _save,
        ),
      ],
    ),
  );

  Widget _buildRow(Skill skill) {
    final level = _levels[skill]!;
    Widget button(IconData icon, String label, int delta, {required bool enabled}) => Tappable(
      label: '$label ${skill.label}',
      onTap: enabled ? () => _change(skill, delta) : null,
      child: CircleAvatar(
        radius: 17,
        backgroundColor: AppColors.primarySoft,
        child: Icon(icon, size: 16, color: enabled ? AppColors.primary : AppColors.disabled),
      ),
    );
    return Column(
      spacing: 6,
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(child: AppText(skill.label, style: AppFonts.bodyBold(14))),
            button(Feather.minus, 'Turunkan', -_step, enabled: level > 0),
            SizedBox(
              width: 34,
              child: AppText(
                '$level',
                textAlign: TextAlign.center,
                style: AppFonts.bodyBold(15, color: AppColors.primaryDark),
              ),
            ),
            button(Feather.plus, 'Naikkan', _step, enabled: level < 100),
          ],
        ),
        ExcludeSemantics(
          child: LinearProgressIndicator(
            value: level / 100,
            minHeight: 8,
            color: AppColors.primary,
            backgroundColor: AppColors.inputBackground,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ],
    );
  }
}
