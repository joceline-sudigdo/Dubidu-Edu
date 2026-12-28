import 'package:flutter/widgets.dart';

import '../../models/registration.dart';
import '../../services/api_errors.dart';
import '../../widgets/dialogs.dart';

/// Pendaftaran ditolak di langkah terakhir. Kalau email/HP sudah terdaftar, kembali ke layar
/// buat akun dengan pesan di kolomnya; selain itu tampilkan popup.
Future<void> handleRegistrationError(
  BuildContext context,
  Registration form,
  Object error,
  String title,
) async {
  if (error is ApiException && error.status == 409) {
    form.contactError = errorMessage(error);
    Navigator.of(context).popUntil((route) => route.settings.name == '/register' || route.isFirst);
    return;
  }
  await showAlert(context, title, errorMessage(error));
}
