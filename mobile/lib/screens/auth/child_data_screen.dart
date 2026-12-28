import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/registration.dart';
import '../../services/validation.dart';
import '../../theme/app_icons.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/choice_chip.dart';
import '../../widgets/date_field.dart';
import '../../widgets/form_screen.dart';
import '../../widgets/primary_button.dart';

/// Data dasar anak: langkah 2 pendaftaran orang tua, atau langkah 1 saat menambah anak.
class ChildDataScreen extends ConsumerStatefulWidget {
  const ChildDataScreen({super.key, this.adding = false});

  /// Menambah anak dari dalam aplikasi.
  final bool adding;

  @override
  ConsumerState<ChildDataScreen> createState() => _ChildDataScreenState();
}

class _ChildDataScreenState extends ConsumerState<ChildDataScreen> {
  late final ChildRegistration _form = ref.read(registrationProvider).child;
  late final _name = TextEditingController(text: _form.name);
  late final _domicile = TextEditingController(text: _form.domicile);
  late DateTime? _birthDate = _form.birthDate;
  late Gender? _gender = _form.gender;
  late SchoolLevel? _level = _form.schoolLevel;

  String? _nameError;
  String? _birthDateError;
  String? _genderError;
  String? _levelError;
  String? _domicileError;

  @override
  void dispose() {
    _name.dispose();
    _domicile.dispose();
    super.dispose();
  }

  void _next() {
    setState(() {
      _nameError = requiredError(_name.text, 'Nama anak', min: 2);
      _birthDateError = _birthDate == null ? 'Pilih tanggal lahir anak.' : null;
      _genderError = _gender == null ? 'Pilih jenis kelamin anak.' : null;
      _levelError = _level == null ? 'Pilih jenjang sekolah anak.' : null;
      _domicileError = requiredError(_domicile.text, 'Domisili anak', min: 3);
    });
    final errors = [_nameError, _birthDateError, _genderError, _levelError, _domicileError];
    if (errors.any((error) => error != null)) return;
    _form
      ..name = _name.text.trim()
      ..birthDate = _birthDate
      ..gender = _gender
      ..schoolLevel = _level
      ..domicile = _domicile.text.trim();
    context.push(widget.adding ? '/tambah-anak/kebutuhan' : '/parent/child-needs');
  }

  @override
  Widget build(BuildContext context) {
    return FormScreen(
      title: widget.adding ? 'Tambah Anak' : 'Data Anak',
      subtitle: widget.adding
          ? 'Lengkapi profil si kecil supaya kami bisa carikan pendamping yang cocok.'
          : 'Informasi dasar untuk mulai mencari pendamping yang tepat.',
      step: widget.adding ? const (1, 2) : const (2, 3),
      children: [
        AppTextField(
          label: 'Nama Anak',
          icon: Feather.user,
          placeholder: 'Contoh: John Doe',
          controller: _name,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          error: _nameError,
          onChanged: (_) => setState(() => _nameError = null),
        ),
        FormGroup(
          label: 'Tanggal Lahir',
          error: _birthDateError,
          children: [
            DateField(
              label: 'Tanggal Lahir',
              placeholder: 'Pilih tanggal lahir',
              value: _birthDate,
              onChanged: (date) => setState(() {
                _birthDate = date;
                _birthDateError = null;
              }),
            ),
          ],
        ),
        FormGroup(
          label: 'Jenis Kelamin',
          error: _genderError,
          children: [
            Row(
              spacing: 12,
              children: [
                for (final (gender, label, icon) in const [
                  (Gender.male, 'Laki-laki', Mci.genderMale),
                  (Gender.female, 'Perempuan', Mci.genderFemale),
                ])
                  Expanded(
                    child: AppChoiceChip(
                      label: label,
                      icon: icon,
                      selected: _gender == gender,
                      onTap: () => setState(() {
                        _gender = gender;
                        _genderError = null;
                      }),
                    ),
                  ),
              ],
            ),
          ],
        ),
        FormGroup(
          label: 'Jenjang Sekolah',
          error: _levelError,
          children: [
            Row(
              spacing: 12,
              children: [
                for (final level in SchoolLevel.values)
                  Expanded(
                    child: AppChoiceChip(
                      label: level.label,
                      selected: _level == level,
                      onTap: () => setState(() {
                        _level = level;
                        _levelError = null;
                      }),
                    ),
                  ),
              ],
            ),
          ],
        ),
        AppTextField(
          label: 'Domisili Anak',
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
