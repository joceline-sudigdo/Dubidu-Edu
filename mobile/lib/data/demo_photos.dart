import '../utils/format.dart';

/// Foto orang-orang di akun demo, nama berkas di `assets/images/avatars/`.
/// Hanya dipakai kalau orangnya belum mengunggah foto sendiri.
const _photos = {
  'devi anggraini': 'devi-anggraini',
  'pras karunia': 'prasetyo-wibowo',
  'prasetyo wibowo': 'prasetyo-wibowo',
  'nielsen dave': 'nielsen-dave',
  'larasati sudigdo': 'larasati-sudigdo',
  'ayas sudigdo': 'ayas-sudigdo',
  'sarah aulia': 'sarah-aulia',
  'sarah putri': 'sarah-putri',
  'rina kartika': 'rina-kartika',
  'dimas prasetyo': 'dimas-prasetyo',
  'nadia putri': 'sarah-putri',
  'bayu saputra': 'bayu-saputra',
  'bayu prakoso': 'bayu-saputra',
  'citra maharani': 'citra-maharani',
  'citra sari': 'citra-sari',
  'kevin aditya': 'kevin-aditya',
  'maya lestari': 'maya-lestari',
  'fajar nugroho': 'fajar-nugroho',
  'intan permata': 'intan-permata',
  'galih ramadhan': 'galih-ramadhan',
  'wulan sari': 'wulan-sari',
  'amanda putri': 'amanda-putri',
  'dimas wicaksono': 'dimas-wicaksono',
  'dr. reni anggraini': 'reni-anggraini',
  'kak ayas': 'ayas-sudigdo',
  'kirana wulan': 'kirana-wulan',
  'sarah wijaya': 'sarah-wijaya',
  'rini hartati': 'rini-hartati',
  'saras elizabeth': 'saras-elizabeth',
  'larasita hadi': 'larasita-hadi',
  'alvin pratama': 'alvin-pratama',
};

/// Dicari dari nama tanpa gelar. Nama depan saja juga bisa.
String? demoPhotoFor(String name) {
  final target = withoutTitle(name).toLowerCase();
  final file =
      _photos[target] ??
      (target.contains(' ')
          ? null
          : _photos.entries.where((e) => e.key.split(' ').first == target).firstOrNull?.value);
  return file == null ? null : 'assets/images/avatars/$file.jpg';
}
