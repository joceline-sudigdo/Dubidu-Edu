import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/account.dart';
import '../../services/api_errors.dart';
import '../../services/session.dart';
import '../../services/validation.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/photo_picker.dart';

enum ContactKind {
  email('email', 'Email', TextInputType.emailAddress),
  phone('nomor HP', 'Nomor HP', TextInputType.phone);

  const ContactKind(this.name, this.title, this.keyboard);

  final String name;
  final String title;
  final TextInputType keyboard;

  /// Tanpa ini nomor HP yang diketik di kolom email ikut lolos, dan sebaliknya.
  String? validate(String value) => switch (this) {
    email when !value.contains('@') => 'Format email belum benar, contoh: nama@email.com.',
    phone when value.contains('@') => 'Nomor HP hanya boleh berisi angka.',
    _ => contactError(value),
  };
}

/// Ganti email atau nomor HP: isi yang baru, lalu konfirmasi dengan kata sandi.
Future<void> editContact(BuildContext context, WidgetRef ref, ContactKind kind) async {
  final session = ref.read(sessionProvider)!;
  final contact = await showPrompt(
    context,
    title: 'Ubah ${kind.name}',
    label: '${kind.title} baru',
    initial: (kind == ContactKind.email ? session.email : session.phone) ?? '',
    keyboardType: kind.keyboard,
    submit: 'Lanjut',
    validate: kind.validate,
  );
  if (contact == null || !context.mounted) return;
  final password = await showPrompt(
    context,
    title: 'Konfirmasi kata sandi',
    message: 'Masukkan kata sandi untuk mengganti ${kind.name} ke $contact.',
    label: 'Kata sandi saat ini',
    password: true,
    validate: (value) => value.isEmpty ? 'Kata sandi wajib diisi.' : null,
  );
  if (password == null || !context.mounted) return;
  await saveChange(
    context,
    () => ref.read(accountActionsProvider).changeContact(contact, password),
    done: '${kind.title} berhasil diganti',
    detail: 'Gunakan data baru ini untuk login berikutnya.',
    failed: '${kind.title} belum diganti',
  );
}

Future<void> editDomicile(BuildContext context, WidgetRef ref) async {
  final domicile = await showPrompt(
    context,
    title: 'Ubah domisili',
    label: 'Domisili',
    initial: ref.read(sessionProvider)?.domicile ?? '',
    validate: (value) => requiredError(value, 'Domisili', min: 3),
  );
  if (domicile == null || !context.mounted) return;
  await saveChange(
    context,
    () => ref.read(accountActionsProvider).changeDomicile(domicile),
    done: 'Domisili tersimpan',
    failed: 'Domisili belum tersimpan',
  );
}

/// [onUploading] dipanggil saat unggahan mulai dan selesai.
Future<void> editPhoto(
  BuildContext context,
  WidgetRef ref, {
  required ValueChanged<bool> onUploading,
}) async {
  final photo = (await pickPhotos(context, ref)).firstOrNull;
  if (photo == null || !context.mounted) return;
  await saveChange(
    context,
    () async {
      onUploading(true);
      try {
        await ref.read(accountActionsProvider).changePhoto(photo.file);
      } finally {
        onUploading(false);
      }
    },
    done: 'Foto berhasil diganti',
    detail: 'Foto profil barumu kini terlihat juga di Komunitas dan chat.',
    failed: 'Foto belum tersimpan',
  );
}

Future<void> saveChange(
  BuildContext context,
  Future<void> Function() action, {
  required String done,
  required String failed,
  String detail = '',
}) async {
  try {
    await action();
    if (context.mounted) await showAlert(context, done, detail, kind: AlertKind.success);
  } on Exception catch (error) {
    if (context.mounted) await showAlert(context, failed, errorMessage(error));
  }
}
