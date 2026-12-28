import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/payment.dart';
import '../../models/tone.dart';
import '../../services/payments.dart';
import '../../services/pdf.dart';
import '../../services/session.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/pill.dart';
import '../../widgets/tappable.dart';

enum _Filter { semua, masuk, keluar }

String _signedAmount(Transaction transaction) =>
    '${transaction.incoming ? '+' : '-'}${formatRupiah(transaction.amount.abs())}';

/// Riwayat transaksi: pembayaran orang tua, serta pendapatan dan pencairan teacher & psikolog.
class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  _Filter _filter = _Filter.semua;

  Future<void> _open(Transaction transaction) async {
    final Transaction(:title, :subtitle, :date, :method, :status) = transaction;
    final amount = _signedAmount(transaction);
    final download = await showConfirm(
      context,
      title,
      '$subtitle\n$date · $method\n$amount · $status',
      confirm: 'Unduh bukti',
      cancel: 'Tutup',
      kind: AlertKind.info,
    );
    if (!download) return;
    try {
      final name = 'Bukti Transaksi $title';
      final bytes = await buildPdf(name, date, [
        pdfSection(
          'Rincian Transaksi',
          rows: [
            ('Transaksi', title),
            ('Keterangan', subtitle),
            ('Metode', method),
            ('Jumlah', amount),
            ('Status', status),
          ],
        ),
      ]);
      await ref.read(pdfSaverProvider).save(bytes, pdfFilename(name, DateTime.now()));
    } on Object {
      if (mounted) {
        await showAlert(context, 'Gagal membuat PDF', 'Coba lagi beberapa saat lagi.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const header = ScreenHeader(title: 'Riwayat Transaksi');
    final async = ref.watch(transactionsProvider);
    final all = async.value;
    if (all == null) {
      return AppScreen(
        header: header,
        children: [
          LoadState(
            error: async.isLoading ? null : async.error,
            onRetry: () => ref.invalidate(transactionsProvider),
          ),
        ],
      );
    }

    final isParent = ref.watch(sessionProvider)?.role == UserRole.parent;
    // penarikan saldo teacher & psikolog bukan pengeluaran, jadi tidak dihitung
    final total = all
        .where((transaction) => transaction.settled && transaction.incoming != isParent)
        .fold(0, (sum, transaction) => sum + transaction.amount.abs());
    final shown = [
      for (final transaction in all)
        if (_filter == _Filter.semua || transaction.incoming == (_filter == _Filter.masuk))
          transaction,
    ];
    return AppScreen(
      header: header,
      children: [
        ClayCard.tone(
          Tone.blue,
          child: Column(
            spacing: 2,
            children: [
              AppText(
                isParent ? 'Total pengeluaran' : 'Total dana diterima',
                variant: AppTextVariant.caption,
              ),
              AppText(
                formatRupiah(total),
                style: AppFonts.heading(26, height: 34, color: AppColors.primaryDark),
              ),
              AppText('${all.length} transaksi tercatat', variant: AppTextVariant.caption),
            ],
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (filter, label) in const [
              (_Filter.semua, 'Semua'),
              (_Filter.masuk, 'Masuk'),
              (_Filter.keluar, 'Keluar'),
            ])
              Pill(
                label,
                tone: Tone.blue,
                large: true,
                solid: filter == _filter,
                background: filter == _filter ? null : Colors.white,
                onTap: () => setState(() => _filter = filter),
              ),
          ],
        ),
        if (shown.isEmpty)
          const EmptyState(
            title: 'Belum ada transaksi',
            subtitle: 'Pembayaran dan pencairan dana akan tercatat di sini.',
          )
        else
          ClayCard(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
            child: Column(
              children: [
                for (final (i, transaction) in shown.indexed) ...[
                  if (i > 0) const Divider(height: 1, color: AppColors.border),
                  _TransactionRow(transaction, onTap: () => _open(transaction)),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow(this.transaction, {required this.onTap});

  final Transaction transaction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tone = transaction.incoming ? Tone.green : Tone.blue;
    return Tappable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          spacing: 12,
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: tone.background,
              child: Icon(
                transaction.incoming ? Feather.arrowDownLeft : Feather.arrowUpRight,
                size: 18,
                color: tone.solid,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: AppText(
                          transaction.title,
                          maxLines: 1,
                          style: AppFonts.bodyBold(15, height: 21),
                        ),
                      ),
                      AppText(
                        _signedAmount(transaction),
                        style: AppFonts.bodyBold(
                          14,
                          color: transaction.incoming ? AppColors.green : null,
                        ),
                      ),
                    ],
                  ),
                  AppText(transaction.subtitle, maxLines: 1, variant: AppTextVariant.caption),
                  const SizedBox(height: 4),
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: AppText(
                          '${transaction.date} · ${transaction.method}',
                          variant: AppTextVariant.caption,
                        ),
                      ),
                      Pill(
                        transaction.status,
                        tone: transaction.settled ? Tone.green : Tone.yellow,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
