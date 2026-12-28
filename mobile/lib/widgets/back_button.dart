import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'tappable.dart';

class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tappable(
      label: 'Kembali',
      borderRadius: BorderRadius.circular(22),
      onTap: onTap ?? () => context.canPop() ? context.pop() : context.go('/login'),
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
}
