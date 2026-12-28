import 'package:cross_file/cross_file.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/registration.dart';
import '../../services/validation.dart';
import '../../theme/app_icons.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/form_screen.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/upload_box.dart';

/// Langkah 1: KTP dan domisili, dipakai orang tua dan shadow teacher.
class IdentityScreen extends ConsumerStatefulWidget {
  const IdentityScreen({super.key, required this.teacher});

  final bool teacher;

  @override
  ConsumerState<IdentityScreen> createState() => _IdentityScreenState();
}

class _IdentityScreenState extends ConsumerState<IdentityScreen> {
  late final Registration _form = ref.read(registrationProvider);
  late XFile? _ktp = _form.ktp;
  late final _domicile = TextEditingController(text: _form.domicile);
  String? _ktpError;
  String? _domicileError;

  @override
  void dispose() {
    _domicile.dispose();
    super.dispose();
  }

  void _next() {
    setState(() {
      _ktpError = _ktp == null ? 'Unggah foto KTP atau kartu identitas.' : null;
      _domicileError = requiredError(_domicile.text, 'Domisili', min: 3);
    });
    if (_ktpError != null || _domicileError != null) return;
    _form
      ..ktp = _ktp
      ..domicile = _domicile.text.trim();
    context.push(widget.teacher ? '/daftar-teacher/pendidikan' : '/parent/child-data');
  }

  @override
  Widget build(BuildContext context) {
    return FormScreen(
      title: 'Verifikasi Identitas',
      subtitle: 'Agar kami merasa aman berinteraksi dengan kamu.',
      step: (1, widget.teacher ? 4 : 3),
      children: [
        FormGroup(
          label: 'KTP/Kartu Identitas',
          error: _ktpError,
          children: [
            UploadBox(
              title: 'Ketuk untuk unggah foto KTP',
              icon: Feather.camera,
              file: _ktp,
              onChanged: (file) => setState(() {
                _ktp = file;
                _ktpError = null;
              }),
            ),
          ],
        ),
        AppTextField(
          label: 'Domisili',
          hint: '(Kota/Kabupaten)',
          icon: Feather.mapPin,
          placeholder: 'Contoh: Malang, Jawa Timur',
          controller: _domicile,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          error: _domicileError,
          onChanged: (_) => setState(() => _domicileError = null),
        ),
        PrimaryButton(title: 'Next', onPressed: _next),
        const SecureNote(),
      ],
    );
  }
}
