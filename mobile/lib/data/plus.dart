import 'package:flutter/widgets.dart';

import '../theme/app_icons.dart';

typedef PlusBenefit = ({IconData icon, String title, String text});

const List<PlusBenefit> parentPlusBenefits = [
  (
    icon: Feather.repeat,
    title: 'Skip tanpa batas',
    text: 'Lihat semua shadow teacher tanpa kuota harian',
  ),
  (
    icon: Feather.messageCircle,
    title: 'Chat banyak pendamping',
    text: 'Diskusi dengan beberapa shadow teacher sekaligus',
  ),
  (
    icon: Feather.users,
    title: 'Tambah lebih dari 1 anak',
    text: 'Kelola profil & report card untuk semua anak',
  ),
  (
    icon: Feather.heart,
    title: 'Diskon konsultasi 20%',
    text: 'Hemat saat konsultasi dengan psikolog mitra',
  ),
];

const List<PlusBenefit> teacherPlusBenefits = [
  (
    icon: Feather.repeat,
    title: 'Skip tanpa batas',
    text: 'Lihat semua profil anak tanpa kuota harian',
  ),
  (
    icon: Feather.trendingUp,
    title: 'Profil lebih terlihat',
    text: 'Muncul lebih atas di pencarian orang tua',
  ),
  (
    icon: Feather.percent,
    title: 'Komisi lebih rendah',
    text: 'Biaya platform turun dari 10% jadi 5%',
  ),
  (icon: Feather.award, title: 'Badge Plus', text: 'Tanda pendamping aktif & profesional'),
];

/// Perbandingan paket. `null` = tidak ada di paket itu, `''` = ada.
typedef PlusComparison = ({String label, String? free, String plus});

const List<PlusComparison> parentPlusComparison = [
  (label: 'Skip per hari', free: '5 teacher', plus: 'Tanpa batas'),
  (label: 'Chat pendamping', free: '1 aktif', plus: 'Tanpa batas'),
  (label: 'Profil anak', free: '1 anak', plus: 'Tanpa batas'),
  (label: 'Diskon psikolog', free: null, plus: '20%'),
];

const List<PlusComparison> teacherPlusComparison = [
  (label: 'Skip per hari', free: '5 anak', plus: 'Tanpa batas'),
  (label: 'Biaya platform', free: '10%', plus: '5%'),
  (label: 'Boost profil', free: null, plus: ''),
  (label: 'Badge Plus', free: null, plus: ''),
];
