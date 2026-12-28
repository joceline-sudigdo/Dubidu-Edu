import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/plus.dart';
import '../../models/plus.dart';
import '../../services/api_errors.dart';
import '../../services/parent_home.dart';
import '../../services/plus.dart';
import '../../services/session.dart';
import '../../services/teacher_home.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/on_visible.dart';
import '../../widgets/plus_card.dart' show plusGold;
import '../../widgets/primary_button.dart';
import '../../widgets/tappable.dart';

/// Dubidu Plus; isinya menyesuaikan peran (orang tua atau shadow teacher).
class PlusScreen extends ConsumerStatefulWidget {
  const PlusScreen({super.key});

  @override
  ConsumerState<PlusScreen> createState() => _PlusScreenState();
}

class _PlusScreenState extends ConsumerState<PlusScreen> {
  PlusPeriod? _selected;
  bool _busy = false;

  Future<void> _subscribe(PlusPeriod period) async {
    setState(() => _busy = true);
    try {
      final paymentId = await ref.read(plusProvider.notifier).subscribe(period);
      if (mounted) context.push('/pembayaran/$paymentId');
    } catch (error) {
      if (mounted) await showAlert(context, 'Belum bisa berlangganan', errorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stop({required bool teacher, required String? until}) async {
    final downgrade = teacher
        ? 'kuota skip kembali 5 anak per hari dan biaya platform kembali 10%.'
        : 'kuota skip kembali 5 teacher per hari dan diskon psikolog tidak berlaku lagi.';
    const title = 'Berhenti langganan?';
    if (ref.read(sessionProvider)?.isDemo != true) {
      // tidak diperpanjang otomatis: cukup tidak membayar periode berikutnya
      return showAlert(
        context,
        title,
        'Dubidu Plus tidak diperpanjang otomatis. Paketmu tetap aktif sampai '
        '${until ?? 'akhir periode'}, setelah itu $downgrade',
      );
    }
    final confirmed = await showConfirm(
      context,
      title,
      'Ini akun demo, jadi Dubidu Plus langsung berhenti sekarang. Setelah itu $downgrade',
      confirm: 'Berhenti sekarang',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(plusProvider.notifier).stopNow();
      ref
        ..invalidate(parentHomeProvider)
        ..invalidate(teacherHomeProvider);
      if (!mounted) return;
      await showAlert(
        context,
        'Langganan dihentikan',
        'Akunmu kembali ke paket Gratis: $downgrade',
      );
    } catch (error) {
      if (mounted) await showAlert(context, 'Belum bisa dihentikan', errorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const header = ScreenHeader(title: 'Dubidu Plus');
    final role = ref.watch(sessionProvider)?.role;
    if (role == UserRole.psychologist) {
      return const AppScreen(
        header: header,
        children: [
          EmptyState(
            title: 'Khusus orang tua & teacher',
            subtitle: 'Akun psikolog mitra sudah mendapat semua fitur profesional.',
          ),
        ],
      );
    }

    final async = ref.watch(plusProvider);
    final offer = async.value;
    final teacher = role == UserRole.teacher;
    return OnVisible(
      onVisible: () => ref.invalidate(plusProvider),
      child: AppScreen(
        header: header,
        children: offer == null
            ? [
                LoadState(
                  error: async.isLoading ? null : async.error,
                  onRetry: () => ref.invalidate(plusProvider),
                ),
              ]
            : [
                _Hero(active: offer.current != null, teacher: teacher),
                const SectionHeader('Yang Kamu Dapatkan'),
                _Benefits(
                  teacher ? teacherPlusBenefits : parentPlusBenefits,
                  active: offer.current != null,
                ),
                const SectionHeader('Gratis vs Plus'),
                _Comparison(teacher ? teacherPlusComparison : parentPlusComparison),
                ..._plans(offer, teacher: teacher),
              ],
      ),
    );
  }

  List<Widget> _plans(PlusOffer offer, {required bool teacher}) {
    final PlusOffer(:plans, :current, :until) = offer;
    if (plans.isEmpty) return const [];
    final wanted = _selected ?? current ?? PlusPeriod.yearly;
    final chosen = plans.where((plan) => plan.period == wanted).firstOrNull ?? plans.first;
    final isCurrent = chosen.period == current;
    return [
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            for (final plan in plans)
              Expanded(
                child: _PlanCard(
                  plan,
                  selected: plan == chosen,
                  active: plan.period == current,
                  onTap: () => setState(() => _selected = plan.period),
                ),
              ),
          ],
        ),
      ),
      PrimaryButton(
        title: switch (current) {
          _ when _busy => 'Memproses…',
          null => 'Langganan ${formatRupiah(chosen.price)}',
          _ when isCurrent => 'Paket Aktif',
          _ => 'Ganti ke ${chosen.title}',
        },
        leading: current == null ? const Icon(Mci.crown, size: 20, color: Colors.white) : null,
        onPressed: _busy || isCurrent ? null : () => _subscribe(chosen.period),
      ),
      if (current != null)
        SoftButton(
          title: 'Berhenti langganan',
          color: AppColors.red,
          onTap: _busy ? null : () => _stop(teacher: teacher, until: until),
        ),
      const AppText(
        'Bayar pakai QRIS atau transfer bank. Tidak diperpanjang otomatis.',
        variant: AppTextVariant.caption,
        textAlign: TextAlign.center,
      ),
    ];
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.active, required this.teacher});

  final bool active;
  final bool teacher;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFF6DB), Color(0xFFFFE39A)],
      ),
      borderRadius: BorderRadius.circular(AppRadius.lg),
      boxShadow: AppShadow.clay,
    ),
    child: Column(
      spacing: 6,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xD9FFFFFF),
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              const Icon(Mci.crown, size: 14, color: plusGold),
              Flexible(
                child: AppText(
                  active ? 'KAMU PENGGUNA PLUS' : 'DUBIDU PLUS',
                  style: AppFonts.bodyBold(12, color: plusGold).copyWith(letterSpacing: 0.6),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Image.asset('assets/images/mascot/wait.png', width: 150, height: 110),
        ),
        AppText(
          teacher ? 'Dampingi lebih banyak anak' : 'Temukan pendamping terbaik lebih cepat',
          textAlign: TextAlign.center,
          style: AppFonts.heading(21, height: 28, color: AppColors.primaryDark),
        ),
        AppText(
          teacher
              ? 'Buka semua fitur untuk shadow teacher yang aktif mencari anak dampingan.'
              : 'Skip tanpa batas, chat banyak pendamping, dan kelola semua anak dalam satu akun.',
          textAlign: TextAlign.center,
          style: AppFonts.body(13, height: 19, color: const Color(0xFF6B5A2A)),
        ),
      ],
    ),
  );
}

class _Benefits extends StatelessWidget {
  const _Benefits(this.benefits, {required this.active});

  final List<PlusBenefit> benefits;
  final bool active;

  @override
  Widget build(BuildContext context) => ClayCard(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
    child: Column(
      children: [
        for (final (i, benefit) in benefits.indexed) ...[
          if (i > 0) const Divider(height: 1, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              spacing: 14,
              children: [
                CircleAvatar(
                  radius: 19,
                  backgroundColor: AppColors.yellowSoft,
                  child: Icon(benefit.icon, size: 18, color: plusGold),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(benefit.title, style: AppFonts.bodyBold(15, height: 22)),
                      AppText(benefit.text, variant: AppTextVariant.caption),
                    ],
                  ),
                ),
                if (active) const Icon(Feather.checkCircle, size: 18, color: AppColors.green),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}

class _Comparison extends StatelessWidget {
  const _Comparison(this.rows);

  final List<PlusComparison> rows;

  @override
  Widget build(BuildContext context) {
    Widget row(Widget label, Widget free, Widget plus) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        spacing: 4,
        children: [
          Expanded(flex: 7, child: label),
          Expanded(flex: 5, child: free),
          Expanded(flex: 5, child: plus),
        ],
      ),
    );
    Widget text(String value, TextStyle style) =>
        AppText(value, textAlign: TextAlign.center, style: style);
    Widget icon(IconData icon, Color color, String label) =>
        Icon(icon, size: 18, color: color, semanticLabel: label);

    return ClayCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
      child: Column(
        children: [
          row(
            const SizedBox.shrink(),
            text('Gratis', AppFonts.bodyBold(14, color: AppColors.textSecondary)),
            text('Plus', AppFonts.bodyBold(14, color: plusGold)),
          ),
          for (final (:label, :free, :plus) in rows) ...[
            const Divider(height: 1, color: AppColors.border),
            row(
              AppText(label, style: AppFonts.body(14)),
              free == null
                  ? icon(Feather.x, AppColors.textMuted, 'Tidak ada')
                  : text(free, AppFonts.body(14)),
              plus.isEmpty
                  ? icon(Feather.check, AppColors.green, 'Ada')
                  : text(plus, AppFonts.bodyBold(14, color: plusGold)),
            ),
          ],
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard(this.plan, {required this.selected, required this.active, required this.onTap});

  final PlusPlan plan;
  final bool selected;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    selected: selected,
    onTap: onTap,
    borderRadius: BorderRadius.circular(AppRadius.lg),
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFFFFF6DB) : Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: selected ? AppColors.yellow : AppColors.border, width: 2),
        boxShadow: AppShadow.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 26),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (plan.badge case final badge?)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.red,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: AppText(badge, style: AppFonts.bodyBold(11, color: Colors.white)),
                  ),
                if (active)
                  AppText('Paket aktif', style: AppFonts.bodyBold(11, color: AppColors.green)),
              ],
            ),
          ),
          AppText(plan.title, style: AppFonts.bodyBold(14, color: AppColors.textSecondary)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: AppText(
              formatRupiah(plan.price),
              style: AppFonts.heading(19, height: 26, color: AppColors.primaryDark),
            ),
          ),
          AppText(plan.note, variant: AppTextVariant.caption),
        ],
      ),
    ),
  );
}
