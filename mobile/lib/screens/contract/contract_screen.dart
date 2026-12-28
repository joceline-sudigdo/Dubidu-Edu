import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/engagement.dart';
import '../../models/tone.dart';
import '../../services/api_errors.dart';
import '../../services/engagements.dart';
import '../../services/session.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/avatar.dart';
import '../../widgets/chat_icon.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/engagement_progress.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/tappable.dart';

/// Rincian kontrak pendampingan, dibuka orang tua maupun shadow teacher.
class ContractScreen extends ConsumerStatefulWidget {
  const ContractScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ContractScreen> createState() => _ContractScreenState();
}

class _ContractScreenState extends ConsumerState<ContractScreen> {
  static const _upcomingShown = 3;

  bool _sending = false;

  Future<void> _extend(Engagement engagement, String partner) async {
    final actions = ref.read(engagementActionsProvider);
    final yes = await showConfirm(
      context,
      'Ajukan perpanjangan?',
      'Kami akan mengirim permintaan perpanjangan ${actions.extensionSessions(engagement)} sesi '
          'ke $partner.',
      confirm: 'Ajukan',
    );
    if (!yes || !mounted) return;
    setState(() => _sending = true);
    try {
      await actions.requestExtension(engagement);
      if (!mounted) return;
      await showAlert(
        context,
        'Perpanjangan diajukan',
        '${withoutTitle(partner)} mendapat notifikasi untuk membahasnya bersamamu di chat.',
        kind: AlertKind.success,
      );
    } on Exception catch (error) {
      if (!mounted) return;
      await showAlert(context, 'Perpanjangan belum terkirim', errorMessage(error));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(contractProvider(widget.id));
    final teacher = ref.watch(sessionProvider.select((s) => s?.role)) == UserRole.teacher;
    final contract = async.value;
    return AppScreen(
      header: const ScreenHeader(title: 'Detail Kontrak'),
      children: contract != null
          ? _build(contract, teacher: teacher)
          : [
              switch (async.error) {
                ApiException(status: 403 || 404) when !async.isLoading => const EmptyState(
                  title: 'Kontrak tidak ditemukan',
                ),
                final error => LoadState(
                  error: async.isLoading ? null : error,
                  onRetry: () => ref.invalidate(contractProvider(widget.id)),
                ),
              },
            ],
    );
  }

  List<Widget> _build(Contract contract, {required bool teacher}) {
    final engagement = contract.engagement;
    final Engagement(:rate, :total, :chatId) = engagement;
    final partner = teacher ? engagement.parentName : engagement.teacherName;
    return [
      _Summary(engagement, teacher: teacher),
      const SectionHeader('Rincian Kontrak'),
      _RowsCard([
        for (final (label, value) in [
          ('Periode', contract.period),
          ('Frekuensi', contract.frequency),
          ('Durasi', contract.duration),
          ('Lokasi', engagement.location ?? '-'),
          ('Tarif per sesi', formatRupiah(rate)),
        ])
          _Row(label: label, value: value),
        _Row(label: 'Nilai kontrak', value: formatRupiah(rate * total), strong: true),
      ]),
      const _IconHeader(icon: Feather.shield, title: 'Pembayaran'),
      _RowsCard([
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: AppText(
            teacher
                ? 'Orang tua membayar per termin. Dana ditahan aman oleh Dubidu dan dicairkan '
                      'setelah sesi & laporan selesai (sudah dipotong biaya platform '
                      '${(contract.platformFee * 100).round()}%).'
                : 'Kamu membayar per termin. Dana ditahan aman oleh Dubidu dan baru diteruskan ke '
                      'teacher setelah sesi & laporan selesai.',
            color: AppColors.textSecondary,
          ),
        ),
        for (final installment in contract.installments)
          _InstallmentRow(
            installment,
            amount: teacher
                ? (installment.amount * (1 - contract.platformFee)).round()
                : installment.amount,
            doneLabel: teacher ? 'Dicairkan' : 'Lunas',
          ),
      ]),
      const _IconHeader(icon: Feather.calendar, title: 'Sesi Berikutnya'),
      _RowsCard([
        if (contract.upcoming.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: AppText('Belum ada sesi yang dijadwalkan.', color: AppColors.textSecondary),
          )
        else
          for (final session in contract.upcoming.take(_upcomingShown))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  AppText(formatLongDate(session.start), style: AppFonts.bodyBold(15)),
                  AppText(
                    '${formatTime(session.start)} - ${formatTime(session.end)}',
                    variant: AppTextVariant.caption,
                  ),
                ],
              ),
            ),
      ]),
      PrimaryButton(
        title: teacher ? 'Chat Orang Tua' : 'Chat Teacher',
        leading: const ChatIcon(),
        onPressed: chatId == null ? null : () => context.push('/chat/$chatId'),
      ),
      SoftButton(
        title: 'Lihat Report Card',
        icon: Feather.edit3,
        color: AppColors.primary,
        height: 54,
        onTap: () =>
            context.push(teacher ? '/teacher/laporan?anak=${engagement.childId}' : '/report-card'),
      ),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 16,
        children: [
          _Link(
            teacher ? 'Lihat profil anak' : 'Lihat profil teacher',
            onTap: () => context.push(
              teacher
                  ? '/teacher/anak/${engagement.childId}'
                  : '/profil-teacher/${engagement.teacherId}',
            ),
          ),
          if (engagement.status == EngagementStatus.active)
            _Link(
              'Ajukan perpanjangan',
              onTap: _sending ? null : () => _extend(engagement, partner),
            ),
        ],
      ),
    ];
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.engagement, {required this.teacher});

  final Engagement engagement;
  final bool teacher;

  @override
  Widget build(BuildContext context) {
    final Engagement(:childName, :childAge, :teacherName, :status) = engagement;
    final child = childAge == null || childAge <= 0 ? childName : '$childName · $childAge tahun';
    return ClayCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Row(
            spacing: 14,
            children: [
              if (teacher)
                BearAvatar(gender: engagement.childGender, size: 72)
              else
                Avatar(
                  name: teacherName,
                  url: engagement.teacherAvatarUrl,
                  size: 72,
                  ring: Colors.white,
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(teacher ? child : teacherName, style: AppFonts.heading(19, height: 26)),
                    AppText(
                      teacher ? 'Orang tua: ${engagement.parentName}' : 'Mendampingi $child',
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
              Pill(status.label, tone: status.tone, solid: true),
            ],
          ),
          if (engagement.tags.isNotEmpty)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final tag in engagement.tags) Pill(tag.label, tone: tag.tone, solid: true),
              ],
            ),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: '${engagement.done} dari ${engagement.total} sesi',
                    style: AppFonts.bodyBold(15),
                    children: [TextSpan(text: ' · ${engagement.phase}', style: AppFonts.body(15))],
                  ),
                ),
              ),
              AppText(
                engagement.progressLabel,
                style: AppFonts.bodyBold(16, color: AppColors.primary),
              ),
            ],
          ),
          EngagementProgress(engagement),
        ],
      ),
    );
  }
}

/// Kartu berisi baris-baris bergaris pemisah.
class _RowsCard extends StatelessWidget {
  const _RowsCard(this.rows);

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => ClayCard(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, row) in rows.indexed) ...[
          if (i > 0) const Divider(height: 1, color: AppColors.border),
          row,
        ],
      ],
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, this.strong = false});

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        spacing: 16,
        children: [
          AppText(label, style: AppFonts.bodyBold(15)),
          Expanded(
            child: AppText(
              value,
              textAlign: TextAlign.right,
              style: strong
                  ? AppFonts.bodyBold(15, color: AppColors.primary)
                  : AppFonts.body(15, color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    ),
  );
}

class _InstallmentRow extends StatelessWidget {
  const _InstallmentRow(this.installment, {required this.amount, required this.doneLabel});

  final Installment installment;
  final int amount;
  final String doneLabel;

  @override
  Widget build(BuildContext context) {
    final done = installment.done;
    final tone = done ? Tone.green : Tone.yellow;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          spacing: 12,
          children: [
            CircleAvatar(
              radius: 21,
              backgroundColor: tone.background,
              child: Icon(
                done ? Feather.checkCircle : Feather.lock,
                size: 20,
                color: tone.foreground,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    '${installment.label} · ${installment.sessions}',
                    style: AppFonts.bodyBold(15),
                  ),
                  AppText(formatRupiah(amount), variant: AppTextVariant.caption),
                ],
              ),
            ),
            Pill(done ? doneLabel : 'Ditahan aman', tone: tone),
          ],
        ),
      ),
    );
  }
}

class _IconHeader extends StatelessWidget {
  const _IconHeader({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Icon(icon, size: 20, color: AppColors.primary),
      ),
      Expanded(child: SectionHeader(title)),
    ],
  );
}

class _Link extends StatelessWidget {
  const _Link(this.label, {required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Padding(
      padding: const EdgeInsets.all(8),
      child: AppText(label, variant: AppTextVariant.link),
    ),
  );
}
