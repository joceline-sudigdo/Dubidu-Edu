import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/child.dart';
import '../../models/skill.dart';
import '../../models/teacher.dart';
import '../../models/tone.dart';
import '../../services/api_client.dart';
import '../../services/api_errors.dart';
import '../../services/favorites.dart';
import '../../services/matching.dart';
import '../../services/parent_home.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/avatar.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/icon_button.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/stars.dart';
import 'add_child.dart';
import 'connect_teacher.dart';
import 'share_teacher.dart';

enum _MenuAction { share, favorite, report }

/// Profil shadow teacher yang dilihat orang tua.
class TeacherProfileScreen extends ConsumerStatefulWidget {
  const TeacherProfileScreen({super.key, required this.id, this.childId});

  final String id;

  /// Anak yang sedang dicarikan; kosong = anak pertama.
  final String? childId;

  @override
  ConsumerState<TeacherProfileScreen> createState() => _TeacherProfileScreenState();
}

class _TeacherProfileScreenState extends ConsumerState<TeacherProfileScreen> {
  bool _connecting = false;

  Future<void> _toggleFavorite() async {
    try {
      final on = await ref
          .read(favoritesProvider.notifier)
          .toggle(FavoriteKind.teachers, widget.id);
      if (!mounted) return;
      await showAlert(context, on ? 'Ditambahkan ke favorit' : 'Dihapus dari favorit', '');
    } on Exception catch (error) {
      if (mounted) await showAlert(context, 'Favorit belum tersimpan', errorMessage(error));
    }
  }

  Future<void> _openMenu(Teacher teacher, {required bool favorite}) async {
    final action = await showOptions(
      context,
      title: teacher.name,
      options: [
        const SheetOption(value: _MenuAction.share, label: 'Bagikan profil', icon: Feather.share2),
        SheetOption(
          value: _MenuAction.favorite,
          label: favorite ? 'Hapus dari favorit' : 'Simpan ke favorit',
          icon: Feather.heart,
        ),
        const SheetOption(
          value: _MenuAction.report,
          label: 'Laporkan',
          icon: Feather.flag,
          destructive: true,
        ),
      ],
    );
    if (!mounted) return;
    switch (action) {
      case _MenuAction.share:
        await shareTeacher(teacher);
      case _MenuAction.favorite:
        await _toggleFavorite();
      case _MenuAction.report:
        await _report();
      case null:
        break;
    }
  }

  Future<void> _report() async {
    final yes = await showConfirm(
      context,
      'Laporkan teacher?',
      'Tim Dubidu akan meninjau laporanmu.',
      confirm: 'Laporkan',
      destructive: true,
    );
    if (!yes) return;
    try {
      await ref.read(apiProvider).post('/content-reports', {
        'targetType': 'USER',
        'targetId': widget.id,
        'reason': 'Profil atau perilaku tidak pantas',
      });
      if (!mounted) return;
      await showAlert(context, 'Laporan terkirim', '', kind: AlertKind.success);
    } on Exception catch (error) {
      if (mounted) await showAlert(context, 'Laporan belum terkirim', errorMessage(error));
    }
  }

  Future<void> _connect(Teacher teacher, Child? child, {required bool connected}) async {
    if (child == null) {
      final add = await showConfirm(
        context,
        'Tambahkan profil anak dulu',
        'Penawaran dikirim atas nama profil anak.',
        confirm: 'Tambah Anak',
        cancel: 'Nanti',
      );
      if (add && mounted) await startAddChild(context, ref);
      return;
    }
    if (!connected) {
      final yes = await showConfirm(
        context,
        'Kirim penawaran?',
        'Pesan penawaran untuk ${child.name} akan dikirim ke ${teacher.name}.',
        confirm: 'Kirim',
      );
      if (!yes || !mounted) return;
    }
    setState(() => _connecting = true);
    await connectTeacher(context, ref, child, teacher);
    if (mounted) setState(() => _connecting = false);
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(teacherProfileProvider(widget.id));
    final matching = ref.watch(matchingProvider);
    // kartu pencarian memuat tingkat respons, jadi didahulukan
    final teacher = matching.teachers[widget.id] ?? profile.value?.teacher;
    if (teacher == null) {
      final error = profile.isLoading ? null : profile.error;
      return AppScreen(
        header: const ScreenHeader(title: 'Profil Teacher'),
        children: [
          if (error is ApiException && error.status == 404)
            const EmptyState(title: 'Profil tidak ditemukan')
          else
            LoadState(
              error: error,
              onRetry: () => ref.invalidate(teacherProfileProvider(widget.id)),
            ),
        ],
      );
    }

    final home = ref.watch(parentHomeProvider).value;
    final child =
        home?.children.where((child) => child.id == widget.childId).firstOrNull ??
        home?.children.firstOrNull;
    final favorite = ref.watch(favoritesProvider)[FavoriteKind.teachers]!.contains(teacher.id);
    // teacher yang sedang mendampingi sudah punya percakapan
    final chatId = home?.teachers.where((active) => active.id == teacher.id).firstOrNull?.chatId;
    final connected = chatId != null || (child != null && matching.isConnected(teacher, child));

    return AppScreen(
      header: ScreenHeader(
        title: 'Profil Teacher',
        sideWidth: 88,
        right: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            CircleIconButton(
              icon: favorite ? Mci.heart : Mci.heartOutline,
              label: favorite ? 'Hapus dari favorit' : 'Simpan ke favorit',
              color: AppColors.red,
              background: favorite ? AppColors.redSoft : Colors.white,
              onTap: _toggleFavorite,
            ),
            CircleIconButton(
              icon: Feather.moreVertical,
              label: 'Menu lainnya',
              onTap: () => _openMenu(teacher, favorite: favorite),
            ),
          ],
        ),
      ),
      footer: PrimaryButton(
        title: connected ? 'Buka Chat' : 'Connect & Kirim Penawaran',
        leading: connected
            ? const ChatIcon()
            : const Icon(Feather.send, size: 20, color: Colors.white),
        // anak belum termuat → jangan sampai dikira belum punya anak
        onPressed: _connecting || home == null
            ? null
            : chatId != null
            ? () => context.push('/chat/$chatId')
            : () => _connect(teacher, child, connected: connected),
      ),
      children: [
        _Hero(
          teacher: teacher,
          match: child == null
              ? null
              : '${matching.score(teacher, child)}% cocok untuk ${child.name}',
        ),
        Row(
          spacing: 10,
          children: [
            for (final (value, label) in [
              ('${teacher.experience} thn', 'Pengalaman'),
              ('${teacher.sessions}', 'Sesi Selesai'),
              (teacher.responseRate == null ? '-' : '${teacher.responseRate}%', 'Respons'),
            ])
              Expanded(
                child: _Stat(value: value, label: label),
              ),
          ],
        ),
        const SectionHeader('Tentang'),
        ClayCard(
          child: AppText(
            teacher.about.isEmpty ? 'Belum ada cerita dari teacher ini.' : teacher.about,
            style: AppFonts.body(15, height: 24),
          ),
        ),
        const SectionHeader('Keahlian'),
        ClayCard(
          child: Column(
            spacing: 12,
            children: [
              for (final skill in teacher.rankedSkills)
                _SkillBar(skill: skill, value: teacher.skills[skill]!),
            ],
          ),
        ),
        const SectionHeader('Info Layanan'),
        ClayCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          child: Column(
            children: [
              _InfoRow(icon: Feather.mapPin, label: 'Domisili', value: teacher.city),
              const Divider(height: 1, color: AppColors.border),
              _InfoRow(
                icon: Feather.creditCard,
                label: 'Tarif',
                value: '${formatRupiah(teacher.price)}/jam',
              ),
            ],
          ),
        ),
        const SectionHeader('Ulasan dari Orang Tua'),
        ..._buildReviews(profile),
      ],
    );
  }

  List<Widget> _buildReviews(AsyncValue<({Teacher teacher, List<TeacherReview> reviews})> profile) {
    final reviews = profile.value?.reviews;
    if (reviews == null) {
      return [
        LoadState(
          error: profile.isLoading ? null : profile.error,
          onRetry: () => ref.invalidate(teacherProfileProvider(widget.id)),
        ),
      ];
    }
    if (reviews.isEmpty) {
      return const [
        ClayCard(
          child: Row(
            spacing: 10,
            children: [
              Icon(Mci.starOutline, size: 22, color: AppColors.textMuted),
              Expanded(
                child: AppText(
                  'Belum ada ulasan. Ulasan muncul setelah orang tua menyelesaikan sesi '
                  'pendampingan bersama teacher ini.',
                  variant: AppTextVariant.caption,
                ),
              ),
            ],
          ),
        ),
      ];
    }
    return [for (final review in reviews) _ReviewCard(review)];
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.teacher, required this.match});

  final Teacher teacher;
  final String? match;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 50),
          child: ClayCard(
            padding: const EdgeInsets.fromLTRB(18, 60, 18, 18),
            child: Column(
              spacing: 6,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 6,
                  children: [
                    Flexible(
                      child: AppText(
                        teacher.name,
                        textAlign: TextAlign.center,
                        style: AppFonts.heading(20, height: 28),
                      ),
                    ),
                    const Icon(Mci.checkDecagram, size: 20, color: AppColors.primary),
                  ],
                ),
                AppText(
                  'Spesialis ${joinSkills(teacher.rankedSkills.take(2))}',
                  textAlign: TextAlign.center,
                  color: AppColors.textSecondary,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 6,
                  children: [
                    const Icon(Mci.star, size: 18, color: AppColors.yellow),
                    if (teacher.reviews > 0) ...[
                      AppText(teacher.ratingText, style: AppFonts.bodyBold(15)),
                      AppText('(${teacher.reviews} ulasan)', variant: AppTextVariant.caption),
                    ] else
                      const AppText('Belum ada ulasan', variant: AppTextVariant.caption),
                  ],
                ),
                if (match != null) Pill(match!, tone: Tone.blue, solid: true, icon: Feather.star),
              ],
            ),
          ),
        ),
        Avatar(
          name: teacher.name,
          url: teacher.avatarUrl,
          size: 100,
          ring: Colors.white,
          viewable: true,
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.primaryDark,
          borderRadius: BorderRadius.circular(AppRadius.md),
          boxShadow: AppShadow.button,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: 3),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          constraints: const BoxConstraints(minHeight: 87),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 4,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: AppText(value, style: AppFonts.heading(22, height: 30, color: Colors.white)),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: AppText(label, style: AppFonts.body(13, color: const Color(0xE6FFFFFF))),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SkillBar extends StatelessWidget {
  const _SkillBar({required this.skill, required this.value});

  final Skill skill;
  final int value;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Row(
        spacing: 10,
        children: [
          SizedBox(
            width: 110,
            child: AppText(skill.label, variant: AppTextVariant.caption, color: AppColors.text),
          ),
          Expanded(
            child: LinearProgressIndicator(
              value: value / 100,
              minHeight: 10,
              color: AppColors.primary,
              backgroundColor: AppColors.inputBackground,
              borderRadius: BorderRadius.circular(5),
            ),
          ),
          SizedBox(
            width: 28,
            child: AppText('$value', textAlign: TextAlign.right, style: AppFonts.bodyBold(13)),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          spacing: 12,
          children: [
            Icon(icon, size: 18, color: AppColors.primary),
            AppText(label, color: AppColors.textSecondary),
            Expanded(
              child: AppText(
                value,
                maxLines: 2,
                textAlign: TextAlign.right,
                style: AppFonts.bodyBold(15),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard(this.review);

  final TeacherReview review;

  @override
  Widget build(BuildContext context) {
    final text = review.text ?? '';
    return ClayCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            spacing: 12,
            children: [
              Avatar(name: review.name, url: review.avatarUrl, size: 40),
              Expanded(child: AppText(review.name, maxLines: 1, style: AppFonts.bodyBold(15))),
              Stars(review.rating),
            ],
          ),
          if (text.isNotEmpty)
            AppText(
              '“$text”',
              style: AppFonts.body(15, height: 22).copyWith(fontStyle: FontStyle.italic),
            ),
        ],
      ),
    );
  }
}
