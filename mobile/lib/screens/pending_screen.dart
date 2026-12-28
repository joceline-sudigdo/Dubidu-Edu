import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../widgets/app_text.dart';
import '../widgets/primary_button.dart';

/// Pengganti sementara untuk layar yang belum dipindahkan. Dihapus setelah semua layar selesai.
class PendingScreen extends StatelessWidget {
  const PendingScreen({super.key, required this.title, this.links = const {}});

  final String title;

  /// Tulisan tombol → alamat tujuan.
  final Map<String, String> links;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: maxContentWidth),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.four),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.three,
                children: [
                  Image.asset('assets/images/mascot/wait.png', height: 160),
                  AppText(title, variant: AppTextVariant.title, textAlign: TextAlign.center),
                  const AppText(
                    'Layar ini sedang dipindahkan ke Flutter.',
                    textAlign: TextAlign.center,
                    color: AppColors.textSecondary,
                  ),
                  for (final MapEntry(key: label, value: path) in links.entries)
                    PrimaryButton(title: label, onPressed: () => context.go(path)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
