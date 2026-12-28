import 'package:cross_file/cross_file.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/registration.dart';
import '../../theme/app_icons.dart';
import '../../widgets/app_text.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/choice_chip.dart';
import '../../widgets/form_screen.dart';
import '../../widgets/need_picker.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/upload_box.dart';

const _bioMin = 20;
const _bioMax = 300;

/// Langkah 3 shadow teacher: pengalaman dan kondisi yang biasa ditangani.
class TeacherExperienceScreen extends ConsumerStatefulWidget {
  const TeacherExperienceScreen({super.key});

  @override
  ConsumerState<TeacherExperienceScreen> createState() => _TeacherExperienceScreenState();
}

class _TeacherExperienceScreenState extends ConsumerState<TeacherExperienceScreen> {
  late final TeacherRegistration _form = ref.read(registrationProvider).teacher;
  late final _bio = TextEditingController(text: _form.bio);
  late final Set<String> _specializations = {..._form.specializations};
  late TeachingExperience? _experience = _form.experience;
  late XFile? _cv = _form.cv;

  String? _experienceError;
  String? _specializationError;
  String? _bioError;

  @override
  void dispose() {
    _bio.dispose();
    super.dispose();
  }

  void _next() {
    final length = _bio.text.trim().length;
    setState(() {
      _experienceError = _experience == null ? 'Pilih lama pengalaman menangani ABK.' : null;
      _specializationError = _specializations.isEmpty
          ? 'Pilih minimal satu spesialisasi kondisi.'
          : null;
      _bioError = length == 0
          ? 'Bio singkat wajib diisi.'
          : length < _bioMin
          ? 'Bio minimal $_bioMin karakter (sekarang $length).'
          : null;
    });
    if ([_experienceError, _specializationError, _bioError].any((error) => error != null)) return;
    _form
      ..experience = _experience
      ..specializations = {..._specializations}
      ..cv = _cv
      ..bio = _bio.text.trim();
    context.push('/daftar-teacher/persetujuan');
  }

  Widget _experienceChip(TeachingExperience experience) => Expanded(
    child: AppChoiceChip(
      label: experience.label,
      selected: _experience == experience,
      onTap: () => setState(() {
        _experience = experience;
        _experienceError = null;
      }),
    ),
  );

  @override
  Widget build(BuildContext context) {
    const levels = TeachingExperience.values;
    return FormScreen(
      title: 'Pengalaman & Spesialisasi',
      subtitle: 'Ceritakan pengalamanmu supaya kami mudah mencarikan anak yang cocok untukmu.',
      step: const (3, 4),
      children: [
        FormGroup(
          label: 'Lama Pengalaman Menangani ABK',
          error: _experienceError,
          children: [
            Row(spacing: 10, children: [for (final e in levels.take(2)) _experienceChip(e)]),
            Row(spacing: 10, children: [for (final e in levels.skip(2)) _experienceChip(e)]),
          ],
        ),
        FormGroup(
          label: 'Spesialisasi Kondisi',
          hint: '(bisa pilih lebih dari satu)',
          error: _specializationError,
          children: [
            NeedPicker(
              selected: _specializations,
              onToggle: (option) => setState(() {
                if (!_specializations.remove(option)) _specializations.add(option);
                _specializationError = null;
              }),
            ),
          ],
        ),
        FormGroup(
          label: 'CV / Portofolio',
          hint: '(opsional)',
          children: [
            UploadBox(
              title: 'Ketuk untuk unggah CV / portofolio',
              icon: Feather.fileText,
              document: true,
              file: _cv,
              onChanged: (file) => setState(() => _cv = file),
            ),
          ],
        ),
        AppTextField(
          label: 'Bio Singkat',
          placeholder: 'Ceritakan sedikit tentang dirimu dan gaya kamu mendampingi anak...',
          controller: _bio,
          multiline: true,
          maxLength: _bioMax,
          textCapitalization: TextCapitalization.sentences,
          error: _bioError,
          onChanged: (_) => setState(() => _bioError = null),
        ),
        AppText(
          '${_bio.text.length}/$_bioMax · minimal $_bioMin karakter',
          variant: AppTextVariant.caption,
          textAlign: TextAlign.right,
        ),
        PrimaryButton(title: 'Next', onPressed: _next),
        const SecureNote(),
      ],
    );
  }
}
