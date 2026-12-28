import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/engagement.dart';
import '../../models/registration.dart';
import '../../models/seeking_child.dart';
import '../../models/tone.dart';
import '../../services/child_matching.dart';
import '../../services/engagements.dart';
import '../../services/teacher_home.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/avatar.dart';
import '../../widgets/chat_icon.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';
import 'child_match_card.dart';
import 'connect_child.dart';

/// Profil anak: murid yang sedang didampingi, atau anak yang mencari pendamping.
class ChildScreen extends ConsumerWidget {
  const ChildScreen({super.key, required this.id});

  final String id;

  static const _header = ScreenHeader(title: 'Profil Anak');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final engagements = ref.watch(engagementsProvider);
    final rows = engagements.value;
    if (rows == null) {
      return AppScreen(
        header: _header,
        children: [
          LoadState(
            error: engagements.isLoading ? null : engagements.error,
            onRetry: () => ref.invalidate(engagementsProvider),
          ),
        ],
      );
    }
    final mine = rows.where((engagement) => engagement.childId == id);
    final engagement =
        mine.where((engagement) => engagement.status == EngagementStatus.active).firstOrNull ??
        mine.firstOrNull;
    if (engagement != null) return _Student(engagement);

    final async = ref.watch(seekingChildProvider(id));
    if (!async.hasValue) {
      return AppScreen(
        header: _header,
        children: [
          LoadState(
            error: async.isLoading ? null : async.error,
            onRetry: () => ref.invalidate(seekingChildProvider(id)),
          ),
        ],
      );
    }
    final child = async.value;
    if (child == null) {
      return const AppScreen(
        header: _header,
        children: [
          EmptyState(
            title: 'Profil tidak ditemukan',
            subtitle: 'Anak ini mungkin sudah tidak mencari pendamping.',
          ),
        ],
      );
    }
    return _Seeking(child);
  }
}

class _Student extends ConsumerWidget {
  const _Student(this.engagement);

  final Engagement engagement;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Engagement(:chatId, :childAge, :childName, :childGender) = engagement;
    final profile = ref
        .watch(teacherHomeProvider)
        .value
        ?.children
        .where((child) => child.id == engagement.childId)
        .firstOrNull;
    final active = engagement.status == EngagementStatus.active;
    return AppScreen(
      header: ChildScreen._header,
      footer: Row(
        spacing: 10,
        children: [
          if (chatId != null)
            Expanded(
              flex: 3,
              child: PrimaryButton(
                title: 'Chat Orang Tua',
                leading: const ChatIcon(),
                onPressed: () => context.push('/chat/$chatId'),
              ),
            ),
          Expanded(
            flex: 2,
            child: SoftButton(
              title: 'Kontrak',
              icon: Feather.fileText,
              color: AppColors.primary,
              height: 56,
              onTap: () => context.push('/kontrak/${engagement.id}'),
            ),
          ),
        ],
      ),
      children: [
        ChildHero(gender: childGender),
        _Title(
          childAge == null ? childName : '$childName · $childAge tahun',
          pill: Pill(
            active ? 'Murid Aktif' : engagement.status.label,
            tone: engagement.status.tone,
            solid: true,
          ),
          info: [childGender.label, if (profile case final child?) child.grade].join(' · '),
        ),
        if (engagement.tags.isNotEmpty)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [for (final tag in engagement.tags) Pill(tag.label, tone: tag.tone)],
          ),
        const SectionHeader('Pendampingan'),
        DetailCard([
          (Feather.user, 'Orang tua', engagement.parentName),
          if (profile case final child?) (Feather.heart, 'Kondisi', child.condition),
          (Feather.calendar, 'Sesi berikutnya', engagement.nextSession ?? 'Belum dijadwalkan'),
          (
            Feather.checkCircle,
            'Progres',
            '${engagement.done} dari ${engagement.total} sesi (${engagement.progressLabel})',
          ),
        ]),
      ],
    );
  }
}

class _Seeking extends ConsumerStatefulWidget {
  const _Seeking(this.child);

  final SeekingChild child;

  @override
  ConsumerState<_Seeking> createState() => _SeekingState();
}

class _SeekingState extends ConsumerState<_Seeking> {
  bool _connecting = false;

  Future<void> _connect(SeekingChild child) => connectChild(
    context,
    ref,
    child,
    onSending: (sending) {
      if (mounted) setState(() => _connecting = sending);
    },
  );

  @override
  Widget build(BuildContext context) {
    final matching = ref.watch(childMatchingProvider);
    final child = matching.children[widget.child.id] ?? widget.child;
    final connected = isChildConnected(matching.connected, child);
    final match = ref.watch(childMatchProvider(child));
    return AppScreen(
      header: ChildScreen._header,
      footer: PrimaryButton(
        title: _connecting ? 'Mengirim...' : (connected ? 'Buka Chat' : connectLabel(child)),
        leading: connected ? const ChatIcon() : null,
        icon: connected ? null : Feather.send,
        onPressed: _connecting ? null : () => _connect(child),
      ),
      children: [
        ChildHero(
          gender: child.gender,
          badge: match == null
              ? null
              : Pill('$match% Cocok', tone: Tone.green, solid: true, icon: Feather.star),
        ),
        _Title(
          child.title,
          pill: const Pill('Mencari Pendamping', tone: Tone.yellow),
          info: [child.gender.label, ?child.grade].join(' · '),
        ),
        ChildDetails(child),
      ],
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.title, {required this.pill, required this.info});

  final String title;
  final Widget pill;
  final String info;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 4,
    children: [
      Wrap(
        spacing: 10,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          AppText(title, style: AppFonts.heading(22, height: 30)),
          pill,
        ],
      ),
      AppText(info, variant: AppTextVariant.caption),
    ],
  );
}

/// Beruang di atas warna anak; foto asli anak tidak ditampilkan.
class ChildHero extends StatelessWidget {
  const ChildHero({super.key, required this.gender, this.badge});

  final Gender gender;
  final Widget? badge;

  @override
  Widget build(BuildContext context) => Container(
    height: 190,
    decoration: BoxDecoration(
      color: childColor(gender),
      borderRadius: BorderRadius.circular(AppRadius.lg),
      boxShadow: AppShadow.clay,
    ),
    child: Stack(
      alignment: Alignment.center,
      children: [
        BearAvatar(gender: gender, size: 130),
        if (badge != null) Positioned(top: 14, left: 14, child: badge!),
      ],
    ),
  );
}

/// Kebutuhan, jadwal, dan catatan keluarga anak yang mencari pendamping.
class ChildDetails extends StatelessWidget {
  const ChildDetails(this.child, {super.key});

  final SeekingChild child;

  @override
  Widget build(BuildContext context) {
    final request = child.request;
    final area = request?.area ?? child.city;
    final distance = child.distanceKm;
    // label server lebih rinci daripada bidangnya
    final needs = child.needLabels.isEmpty ? child.tags : child.needLabels;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        if (area != null)
          Row(
            spacing: 6,
            children: [
              const Icon(Feather.mapPin, size: 15, color: AppColors.primary),
              Expanded(
                child: AppText(distance == null ? area : '$area · ${formatDistance(distance)}'),
              ),
            ],
          ),
        if (needs.isNotEmpty)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [for (final need in needs) Pill(need, tone: Tone.blue)],
          ),
        const SectionHeader('Kebutuhan & Jadwal'),
        if (request == null)
          DetailCard([
            if (child.parent case final parent?) (Feather.user, 'Orang tua', parent),
            (Feather.messageCircle, 'Jadwal dan biaya', 'Dibahas bersama orang tua lewat chat'),
          ])
        else ...[
          DetailCard([
            (
              Feather.user,
              'Orang tua',
              '${child.parent} · ${request.parentRating} (${request.parentReviews} ulasan)',
            ),
            (Feather.target, 'Tujuan utama', request.goal),
            (
              Feather.calendar,
              'Jadwal',
              '${request.timesPerWeek}x seminggu, ${request.timeOfDay} (${request.days})',
            ),
            (Feather.clock, 'Durasi', request.hours),
            (Feather.home, 'Sistem', request.system),
            (Feather.creditCard, 'Budget per sesi', formatRupiah(request.budget)),
          ]),
          const SectionHeader('Catatan Keluarga'),
          ClayCard.tone(Tone.yellow, child: AppText(request.note)),
        ],
      ],
    );
  }
}

class DetailCard extends StatelessWidget {
  const DetailCard(this.rows, {super.key});

  final List<(IconData icon, String label, String value)> rows;

  @override
  Widget build(BuildContext context) => ClayCard(
    child: Column(
      spacing: 14,
      children: [
        for (final (icon, label, value) in rows)
          MergeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: AppColors.primarySoft,
                  child: Icon(icon, size: 16, color: AppColors.primary),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(label, variant: AppTextVariant.caption),
                      AppText(value, style: AppFonts.bodyBold(15)),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
