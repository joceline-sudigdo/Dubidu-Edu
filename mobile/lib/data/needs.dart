import 'package:flutter/widgets.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme.dart';

typedef NeedGroup = ({String title, IconData icon, Color color, List<String> options});

/// Kebutuhan anak, dipakai di data anak dan spesialisasi shadow teacher.
const List<NeedGroup> needGroups = [
  (
    title: 'Komunikasi',
    icon: Mci.accountVoice,
    color: AppColors.green,
    options: ['Speech delay', 'Sulit menyampaikan kebutuhan', 'Kesulitan memahami instruksi'],
  ),
  (
    title: 'Sosial',
    icon: Mci.accountGroup,
    color: AppColors.red,
    options: [
      'Sulit berinteraksi dengan teman',
      'Kurang kontak mata',
      'Sulit bergiliran & berbagi',
    ],
  ),
  (
    title: 'Akademik',
    icon: Mci.bookOpenVariant,
    color: AppColors.yellow,
    options: ['Sulit fokus & konsentrasi', 'Kesulitan membaca & menulis', 'Kesulitan berhitung'],
  ),
  (
    title: 'Sensorik',
    icon: Mci.earHearing,
    color: AppColors.primary,
    options: [
      'Sensitif terhadap suara',
      'Sensitif terhadap sentuhan',
      'Mencari stimulasi berlebih',
    ],
  ),
];
