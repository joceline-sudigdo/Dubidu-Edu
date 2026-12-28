import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import '../widgets/app_screen.dart';
import '../widgets/app_text.dart';
import '../widgets/primary_button.dart';

/// Pengganti sementara untuk layar yang belum dibuat. Dihapus setelah semua layar selesai.
class PendingScreen extends ConsumerWidget {
  const PendingScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return AppScreen(
      header: context.canPop() ? ScreenHeader(title: title) : null,
      children: [
        const SizedBox(height: 80),
        Image.asset('assets/images/mascot/wait.png', height: 160),
        AppText(title, variant: AppTextVariant.title, textAlign: TextAlign.center),
        AppText(
          'Halo, ${session?.nickname ?? ''}! Layar ini sedang disiapkan.',
          textAlign: TextAlign.center,
          color: AppColors.textSecondary,
        ),
        PrimaryButton(
          title: 'Keluar',
          color: AppColors.red,
          onPressed: () => ref.read(authProvider).signOut(),
        ),
      ],
    );
  }
}
