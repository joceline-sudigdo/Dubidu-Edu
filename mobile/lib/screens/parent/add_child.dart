import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/registration.dart';
import '../../services/parent_home.dart';
import '../../widgets/dialogs.dart';

/// Tambah anak khusus Dubidu Plus; tanpa Plus ditawari berlangganan. Anak pertama selalu gratis.
Future<void> startAddChild(BuildContext context, WidgetRef ref) async {
  final home = ref.read(parentHomeProvider).value;
  if (home == null) return;
  if (home.plus || home.children.isEmpty) {
    ref.invalidate(registrationProvider);
    await context.push('/tambah-anak');
    return;
  }
  final open = await showConfirm(
    context,
    'Khusus Dubidu Plus',
    'Kelola lebih dari satu anak, lengkap dengan profil kebutuhan dan report card masing-masing, '
        'dengan Dubidu Plus.',
    confirm: 'Lihat Plus',
    cancel: 'Nanti saja',
  );
  if (open && context.mounted) await context.push('/plus');
}
