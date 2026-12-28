import 'package:cross_file/cross_file.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/registration.dart';
import '../../services/validation.dart';
import '../../theme/app_icons.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/choice_chip.dart';
import '../../widgets/form_screen.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/upload_box.dart';

const _educationLevels = ['SMA/SMK', 'D3', 'S1', 'S2'];

/// Langkah 2 shadow teacher: pendidikan dan sertifikat.
class TeacherEducationScreen extends ConsumerStatefulWidget {
  const TeacherEducationScreen({super.key});

  @override
  ConsumerState<TeacherEducationScreen> createState() => _TeacherEducationScreenState();
}

class _TeacherEducationScreenState extends ConsumerState<TeacherEducationScreen> {
  late final TeacherRegistration _form = ref.read(registrationProvider).teacher;
  late final _institution = TextEditingController(text: _form.institution);
  late final _major = TextEditingController(text: _form.major);
  late String? _education = _form.education;
  late XFile? _diploma = _form.diploma;
  late XFile? _certificate = _form.certificate;

  String? _educationError;
  String? _institutionError;
  String? _majorError;
  String? _diplomaError;

  @override
  void dispose() {
    _institution.dispose();
    _major.dispose();
    super.dispose();
  }

  void _next() {
    setState(() {
      _educationError = _education == null ? 'Pilih pendidikan terakhir.' : null;
      _institutionError = requiredError(_institution.text, 'Institusi / universitas', min: 3);
      _majorError = requiredError(_major.text, 'Jurusan', min: 3);
      _diplomaError = _diploma == null ? 'Unggah ijazah terakhir dalam format PDF.' : null;
    });
    final errors = [_educationError, _institutionError, _majorError, _diplomaError];
    if (errors.any((error) => error != null)) return;
    _form
      ..education = _education
      ..institution = _institution.text.trim()
      ..major = _major.text.trim()
      ..diploma = _diploma
      ..certificate = _certificate;
    context.push('/daftar-teacher/pengalaman');
  }

  @override
  Widget build(BuildContext context) {
    return FormScreen(
      title: 'Pendidikan & Sertifikasi',
      subtitle: 'Bantu kami memverifikasi kualifikasi kamu sebagai shadow teacher terpercaya.',
      step: const (2, 4),
      children: [
        FormGroup(
          label: 'Pendidikan Terakhir',
          error: _educationError,
          children: [
            Row(
              spacing: 8,
              children: [
                for (final level in _educationLevels)
                  Expanded(
                    child: AppChoiceChip(
                      label: level,
                      selected: _education == level,
                      onTap: () => setState(() {
                        _education = level;
                        _educationError = null;
                      }),
                    ),
                  ),
              ],
            ),
          ],
        ),
        AppTextField(
          label: 'Institusi / Universitas',
          icon: Feather.book,
          placeholder: 'Contoh: Universitas Negeri Malang',
          controller: _institution,
          textCapitalization: TextCapitalization.words,
          error: _institutionError,
          onChanged: (_) => setState(() => _institutionError = null),
        ),
        AppTextField(
          label: 'Jurusan',
          icon: Feather.bookmark,
          placeholder: 'Contoh: Pendidikan Luar Biasa',
          controller: _major,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          error: _majorError,
          onChanged: (_) => setState(() => _majorError = null),
        ),
        FormGroup(
          label: 'Ijazah Terakhir',
          error: _diplomaError,
          children: [
            UploadBox(
              title: 'Ketuk untuk unggah ijazah',
              icon: Feather.uploadCloud,
              document: true,
              file: _diploma,
              onChanged: (file) => setState(() {
                _diploma = file;
                _diplomaError = null;
              }),
            ),
          ],
        ),
        FormGroup(
          label: 'Sertifikat Relevan',
          hint: '(opsional)',
          children: [
            UploadBox(
              title: 'Ketuk untuk unggah sertifikat pelatihan',
              icon: Feather.award,
              document: true,
              file: _certificate,
              onChanged: (file) => setState(() => _certificate = file),
            ),
          ],
        ),
        PrimaryButton(title: 'Next', onPressed: _next),
        const SecureNote(),
      ],
    );
  }
}
