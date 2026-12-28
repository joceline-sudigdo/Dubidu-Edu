import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../router/role_tabs.dart';
import '../services/session.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'tappable.dart';

class AppBackButton extends ConsumerWidget {
  const AppBackButton({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Tappable(
      label: 'Kembali',
      borderRadius: BorderRadius.circular(22),
      onTap: onTap ?? () => _leave(context, ref),
      child: Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: AppShadow.soft,
        ),
        child: const Icon(Feather.chevronLeft, size: 24, color: AppColors.text),
      ),
    );
  }

  /// Halaman yang dibuka langsung (web, tautan) tidak punya halaman sebelumnya.
  void _leave(BuildContext context, WidgetRef ref) {
    if (context.canPop()) return context.pop();
    context.go(ref.read(sessionProvider)?.role.tabs.home ?? '/login');
  }
}
