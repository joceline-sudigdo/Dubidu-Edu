import 'package:material_ui/material_ui.dart';

import '../services/api_errors.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';
import 'primary_button.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        spacing: 6,
        children: [
          Image.asset('assets/images/mascot/wait.png', width: 220, height: 150),
          AppText(title, textAlign: TextAlign.center, style: AppFonts.heading(20)),
          if (subtitle != null)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: AppText(
                subtitle!,
                variant: AppTextVariant.caption,
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }
}

/// Isi halaman selama datanya dimuat, atau saat gagal dimuat.
class LoadState extends StatelessWidget {
  const LoadState({super.key, required this.error, required this.onRetry});

  /// `null` = masih memuat.
  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (error case final error?) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          EmptyState(title: 'Belum bisa dimuat', subtitle: errorMessage(error)),
          PrimaryButton(title: 'Coba lagi', onPressed: onRetry),
        ],
      );
    }
    return Semantics(
      label: 'Memuat',
      child: const Padding(
        padding: EdgeInsets.symmetric(vertical: 80),
        child: Center(child: CircularProgressIndicator()),
      ),
    );
  }
}
