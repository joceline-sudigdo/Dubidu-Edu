enum PaymentStatus { pending, verifying, paid, failed, expired }

class Payment {
  Payment.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      invoiceNo = json['invoiceNo'] as String,
      total = json['amountDue'] as int? ?? json['amount'] as int,
      status = PaymentStatus.values.byName((json['status'] as String).toLowerCase()),
      rejectReason = json['rejectReason'] as String?;

  final String id;
  final String invoiceNo;

  /// Yang harus dibayar, termasuk kode unik.
  final int total;
  final PaymentStatus status;

  /// Alasan admin menolak bukti transfer sebelumnya.
  final String? rejectReason;
}

/// Petunjuk transfer untuk satu tagihan.
class TransferGuide {
  TransferGuide.fromJson(Map<String, dynamic> json)
    : amount = json['amountDue'] as int,
      uniqueCode = json['uniqueCode'] as int,
      expiresAt = DateTime.parse(json['expiresAt'] as String),
      methods = [
        for (final method in json['methods'] as List)
          TransferMethod.fromJson(method as Map<String, dynamic>),
      ];

  /// Nominal persis yang harus ditransfer.
  final int amount;
  final int uniqueCode;
  final DateTime expiresAt;
  final List<TransferMethod> methods;
}

/// Tujuan transfer: QRIS atau rekening bank.
class TransferMethod {
  TransferMethod.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      isQris = json['type'] == 'QRIS',
      label = json['label'] as String,
      bankName = json['bankName'] as String?,
      accountNumber = json['accountNumber'] as String?,
      accountName = json['accountName'] as String,
      qrImageUrl = json['qrImageUrl'] as String?,
      qrText = json['qrString'] as String?,
      instructions = json['instructions'] as String?;

  final String id;
  final bool isQris;
  final String label;
  final String? bankName;
  final String? accountNumber;
  final String accountName;

  /// Gambar QRIS biasa; nominalnya diketik sendiri.
  final String? qrImageUrl;

  /// Isi QRIS yang nominalnya sudah terisi.
  final String? qrText;
  final String? instructions;
}

/// Satu baris riwayat transaksi: pembayaran, pendapatan, atau penarikan saldo.
class Transaction {
  Transaction.fromJson(Map<String, dynamic> json)
    : title = json['title'] as String,
      subtitle = json['subtitle'] as String,
      amount = json['amount'] as int,
      method = json['method'] as String,
      date = json['date'] as String,
      status = json['status'] as String;

  final String title;
  final String subtitle;

  /// Negatif = uang keluar.
  final int amount;
  final String method;
  final String date;

  /// "Berhasil" atau "Diproses".
  final String status;

  bool get incoming => amount > 0;
  bool get settled => status == 'Berhasil';
}
