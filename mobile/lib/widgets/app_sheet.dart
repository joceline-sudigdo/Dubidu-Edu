import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';
import 'tappable.dart';

/// Buka lembar isian dari bawah layar. [builder] mengembalikan [AppSheet].
Future<T?> showAppSheet<T>(BuildContext context, WidgetBuilder builder) => showModalBottomSheet<T>(
  context: context,
  backgroundColor: Colors.white,
  barrierColor: const Color(0x731E3250),
  useRootNavigator: true, // di atas tab juga
  isScrollControlled: true,
  useSafeArea: true,
  constraints: const BoxConstraints(maxWidth: maxContentWidth),
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
  ),
  builder: builder,
);

/// Isi lembar: judul, bagian yang bisa digulir, dan tombol utama yang selalu terlihat.
class AppSheet extends StatelessWidget {
  const AppSheet({super.key, required this.title, required this.children, required this.footer});

  final String title;
  final List<Widget> children;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      // naik saat keyboard terbuka
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            const SheetHandle(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 12, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: AppText(title, style: AppFonts.heading(18, height: 26)),
                    ),
                  ),
                  Tappable(
                    label: 'Tutup',
                    onTap: () => Navigator.of(context).pop(),
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Feather.x, size: 22, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: children,
                ),
              ),
            ),
            Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 16), child: footer),
          ],
        ),
      ),
    );
  }
}

/// Garis kecil tanda lembar bisa ditarik.
class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 44,
      height: 5,
      decoration: BoxDecoration(color: AppColors.disabled, borderRadius: BorderRadius.circular(3)),
    ),
  );
}
