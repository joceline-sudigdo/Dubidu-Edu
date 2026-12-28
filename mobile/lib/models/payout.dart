import 'tone.dart';

/// Rekening tujuan pencairan; nomornya hanya 4 angka terakhir.
class PayoutAccount {
  PayoutAccount.fromJson(Map<String, dynamic> json)
    : bank = json['bankName'] as String,
      number = json['accountNumberMasked'] as String,
      owner = json['accountName'] as String? ?? '-';

  final String bank;
  final String number;
  final String owner;

  /// "BCA •••• 4821"
  String get label => '$bank $number';
}

/// Pendapatan yang bisa dicairkan.
class PayoutBalance {
  PayoutBalance.fromJson(Map<String, dynamic> json)
    : available = json['available'] as int,
      held = json['held'] as int,
      heldNote = json['heldNote'] as String,
      earned = json['totalEarned'] as int? ?? 0,
      minimum = json['minPayout'] as int,
      fee = json['payoutFee'] as int,
      account = json['account'] == null
          ? null
          : PayoutAccount.fromJson(json['account'] as Map<String, dynamic>);

  final int available;

  /// Pembayaran orang tua yang belum dikonfirmasi.
  final int held;
  final String heldNote;

  /// Seluruh pendapatan sejak bergabung, termasuk yang sudah dicairkan.
  final int earned;
  final int minimum;
  final int fee;
  final PayoutAccount? account;
}

enum PayoutStatus {
  pending('Diproses', Tone.yellow),
  transferred('Berhasil', Tone.green),
  rejected('Ditolak', Tone.red);

  const PayoutStatus(this.label, this.tone);

  final String label;
  final Tone tone;
}

class Payout {
  Payout.fromJson(Map<String, dynamic> json)
    : amount = json['amount'] as int,
      date = json['date'] as String,
      destination = '${json['bankName']} ${json['accountNumberMasked']}',
      status = PayoutStatus.values.byName((json['status'] as String).toLowerCase()),
      rejectReason = json['rejectReason'] as String?;

  final int amount;
  final String date;
  final String destination;
  final PayoutStatus status;
  final String? rejectReason;
}
