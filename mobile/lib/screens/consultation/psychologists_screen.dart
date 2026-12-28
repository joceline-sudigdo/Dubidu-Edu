import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/consultation.dart';
import '../../models/tone.dart';
import '../../services/api_errors.dart';
import '../../services/consult_sessions.dart';
import '../../services/consultations.dart';
import '../../services/favorites.dart';
import '../../services/parent_home.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/avatar.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/edge_scroll.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/icon_button.dart';
import '../../widgets/on_visible.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/search_field.dart';
import 'upcoming_card.dart';

const _all = 'Semua';
const _filters = [_all, 'ADHD', 'Autisme', 'Speech Delay'];

/// Daftar psikolog mitra yang bisa dipesan.
class PsychologistsScreen extends ConsumerStatefulWidget {
  const PsychologistsScreen({super.key});

  @override
  ConsumerState<PsychologistsScreen> createState() => _PsychologistsScreenState();
}

class _PsychologistsScreenState extends ConsumerState<PsychologistsScreen> {
  final _query = TextEditingController();
  String _filter = _all;
  bool _cheapestFirst = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  bool _matches(Psychologist psychologist) {
    final query = _query.text.trim().toLowerCase();
    return (_filter == _all || psychologist.categories.contains(_filter)) &&
        [
          psychologist.name,
          psychologist.title,
          ...psychologist.tags,
        ].any((text) => text.toLowerCase().contains(query));
  }

  Future<void> _toggleFavorite(String id) async {
    try {
      await ref.read(favoritesProvider.notifier).toggle(FavoriteKind.psychologists, id);
    } on Exception catch (error) {
      if (mounted) await showAlert(context, 'Favorit belum tersimpan', errorMessage(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(psychologistsProvider);
    final all = async.value;
    return OnVisible(
      // sepulang dari pembayaran, konsultasi barunya ikut tampil
      onVisible: () => ref.invalidate(upcomingConsultsProvider),
      child: AppScreen(
        header: const ScreenHeader(title: 'Konsultasi Psikolog'),
        children: all == null
            ? [
                LoadState(
                  error: async.isLoading ? null : async.error,
                  onRetry: () => ref.invalidate(psychologistsProvider),
                ),
              ]
            : _buildList(all),
      ),
    );
  }

  List<Widget> _buildList(List<Psychologist> all) {
    final plus = ref.watch(parentHomeProvider).value?.plus ?? false;
    final favorites = ref.watch(favoritesProvider)[FavoriteKind.psychologists]!;
    final shown = all.where(_matches).toList()
      ..sort(
        (a, b) => _cheapestFirst
            ? a.price(plus: plus).total.compareTo(b.price(plus: plus).total)
            : b.rating.compareTo(a.rating),
      );
    final upcoming = ref.watch(upcomingConsultsProvider).value ?? const [];
    return [
      if (upcoming.isNotEmpty) ...[
        const SectionHeader('Konsultasi Mendatang'),
        for (final session in upcoming) UpcomingCard(session, key: ValueKey(session.id)),
        const SectionHeader('Pesan Konsultasi'),
      ],
      SearchField(
        controller: _query,
        hint: 'Cari psikolog atau spesialisasi...',
        onChanged: () => setState(() {}),
      ),
      EdgeScroll(
        children: [
          for (final filter in _filters)
            Pill(
              filter,
              tone: Tone.blue,
              large: true,
              solid: _filter == filter,
              background: _filter == filter ? null : Colors.white,
              onTap: () => setState(() => _filter = filter),
            ),
        ],
      ),
      Row(
        spacing: 8,
        children: [
          Expanded(
            child: AppText(
              'Ditemukan ${shown.length} Psikolog Tersertifikasi',
              variant: AppTextVariant.caption,
            ),
          ),
          Pill(
            _cheapestFirst ? 'Harga Terendah' : 'Rating Tertinggi',
            large: true,
            trailingIcon: Feather.chevronDown,
            background: Colors.white,
            onTap: () => setState(() => _cheapestFirst = !_cheapestFirst),
          ),
        ],
      ),
      _PlusBanner(active: plus),
      for (final psychologist in shown)
        _PsychologistCard(
          psychologist,
          key: ValueKey(psychologist.id),
          price: psychologist.price(plus: plus),
          favorite: favorites.contains(psychologist.id),
          onToggleFavorite: () => _toggleFavorite(psychologist.id),
        ),
      if (shown.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 20),
          child: AppText(
            'Belum ada psikolog yang cocok dengan pencarianmu.',
            variant: AppTextVariant.caption,
            textAlign: TextAlign.center,
          ),
        ),
      ClayCard.tone(
        Tone.gray,
        child: Column(
          spacing: 4,
          children: [
            AppText(
              'Pendampingan Ramah & Rahasia Terjamin',
              textAlign: TextAlign.center,
              style: AppFonts.bodyBold(15),
            ),
            const AppText(
              'Semua psikolog terdaftar di HIMPSI dan tersertifikasi penanganan anak '
              'neurodivergen.',
              variant: AppTextVariant.caption,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ];
  }
}

class _PlusBanner extends StatelessWidget {
  const _PlusBanner({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) => ClayCard.tone(
    Tone.yellow,
    padding: const EdgeInsets.all(14),
    child: Row(
      spacing: 12,
      children: [
        const CircleAvatar(
          radius: 22,
          backgroundColor: AppColors.yellow,
          child: Icon(Mci.crown, size: 22, color: AppColors.yellowDark),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                active ? 'Diskon Plus aktif' : 'Hemat $plusConsultationDiscount% dengan Plus',
                style: AppFonts.bodyBold(14),
              ),
              AppText(
                active
                    ? 'Harga di bawah sudah termasuk potongan $plusConsultationDiscount%'
                    : 'Potongan untuk setiap konsultasi psikolog',
                variant: AppTextVariant.caption,
                color: AppColors.text,
              ),
            ],
          ),
        ),
        Pill(
          active ? 'Kelola' : 'Cek Paket',
          large: true,
          background: Colors.white,
          onTap: () => context.push('/plus'),
        ),
      ],
    ),
  );
}

class _PsychologistCard extends StatelessWidget {
  const _PsychologistCard(
    this.psychologist, {
    super.key,
    required this.price,
    required this.favorite,
    required this.onToggleFavorite,
  });

  final Psychologist psychologist;
  final ConsultationPrice price;
  final bool favorite;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final badge = psychologist.badge ?? 'Psikolog Mitra';
    return ClayCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            spacing: 12,
            children: [
              Avatar(name: psychologist.name, url: psychologist.avatarUrl, size: 76),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 3,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      spacing: 6,
                      children: [
                        Flexible(
                          child: Pill(
                            badge,
                            tone: badge.contains('Top')
                                ? Tone.yellow
                                : badge.contains('Online')
                                ? Tone.green
                                : Tone.blue,
                          ),
                        ),
                        PsychologistRating(psychologist),
                      ],
                    ),
                    Row(
                      spacing: 5,
                      children: [
                        Flexible(
                          child: AppText(
                            psychologist.name,
                            style: AppFonts.headingSemiBold(16, height: 22),
                          ),
                        ),
                        const Icon(Mci.checkDecagram, size: 17, color: AppColors.primary),
                      ],
                    ),
                    AppText(psychologist.experience, variant: AppTextVariant.caption),
                    if (psychologist.place case final place?)
                      Row(
                        spacing: 6,
                        children: [
                          const CircleAvatar(radius: 3, backgroundColor: AppColors.green),
                          Flexible(
                            child: AppText(
                              place,
                              maxLines: 2,
                              style: AppFonts.bodyBold(13, color: AppColors.green),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (index, tag) in psychologist.tags.indexed)
                Pill(tag, tone: index < 2 ? Tone.blue : Tone.gray),
            ],
          ),
          const Divider(height: 1, color: AppColors.border),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              if (price.percent > 0)
                Row(
                  spacing: 6,
                  children: [
                    AppText(
                      formatRupiah(price.base),
                      style: AppFonts.body(
                        13,
                        color: AppColors.textSecondary,
                      ).copyWith(decoration: TextDecoration.lineThrough),
                    ),
                    Pill('-${price.percent}%', tone: Tone.red),
                  ],
                )
              else
                const AppText('Biaya per sesi', variant: AppTextVariant.caption),
              Row(
                spacing: 5,
                children: [
                  AppText(
                    formatRupiah(price.total),
                    style: AppFonts.heading(19, height: 26, color: AppColors.primary),
                  ),
                  AppText('/ ${psychologist.duration} mnt', variant: AppTextVariant.caption),
                ],
              ),
            ],
          ),
          Row(
            spacing: 10,
            children: [
              CircleIconButton(
                icon: favorite ? Mci.heart : Mci.heartOutline,
                label: favorite ? 'Hapus dari favorit' : 'Tambah ke favorit',
                color: AppColors.red,
                onTap: onToggleFavorite,
              ),
              Expanded(
                child: PrimaryButton(
                  title: 'Booking',
                  height: 46,
                  leading: const Icon(Feather.calendar, size: 18, color: Colors.white),
                  onPressed: () => context.push('/pesan-konsultasi/${psychologist.id}'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class PsychologistRating extends StatelessWidget {
  const PsychologistRating(this.psychologist, {super.key});

  final Psychologist psychologist;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Rating ${psychologist.rating.toStringAsFixed(1)} dari ${psychologist.reviews} ulasan',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        const Icon(Mci.star, size: 15, color: AppColors.yellow),
        AppText(psychologist.rating.toStringAsFixed(1), style: AppFonts.bodyBold(13)),
        AppText('(${psychologist.reviews})', variant: AppTextVariant.caption),
      ],
    ),
  );
}
