import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';
import 'back_button.dart';

/// Kerangka layar formulir: tombol kembali, langkah, judul, lalu isi yang bisa digulir.
class FormScreen extends StatefulWidget {
  const FormScreen({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.step,
    this.showBack = true,
    this.onBack,
    this.onReachEnd,
  });

  final String title;
  final String? subtitle;

  /// (langkah sekarang, jumlah langkah)
  final (int, int)? step;
  final bool showBack;
  final VoidCallback? onBack;

  /// Dipanggil sekali saat pengguna sampai di bagian bawah, atau isinya muat tanpa digulir.
  final VoidCallback? onReachEnd;
  final List<Widget> children;

  @override
  State<FormScreen> createState() => _FormScreenState();
}

class _FormScreenState extends State<FormScreen> {
  static const _endThreshold = 48.0;

  bool _reachedEnd = false;

  void _check(ScrollMetrics metrics) {
    if (_reachedEnd || widget.onReachEnd == null || metrics.extentAfter > _endThreshold) return;
    _reachedEnd = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onReachEnd!();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SizedBox.expand(
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(1, -0.6),
              end: Alignment(-0.2, 0),
              colors: [Color(0x29FFCB4C), Color(0x00FFCB4C)],
            ),
          ),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(0.2, 0.1),
                end: Alignment(-1, 0.9),
                colors: [Color(0x003D7ABD), Color(0x1F3D7ABD)],
              ),
            ),
            child: SafeArea(
              child: NotificationListener<ScrollMetricsNotification>(
                onNotification: (notification) {
                  _check(notification.metrics);
                  return false;
                },
                child: NotificationListener<ScrollUpdateNotification>(
                  onNotification: (notification) {
                    if (notification.depth == 0) _check(notification.metrics);
                    return false;
                  },
                  child: SingleChildScrollView(
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: maxContentWidth - 48),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 18,
                          children: [
                            if (widget.showBack)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: AppBackButton(onTap: widget.onBack),
                              ),
                            if (widget.step case (final current, final total))
                              Padding(
                                padding: const EdgeInsets.only(top: 14),
                                child: _StepProgress(current: current, total: total),
                              ),
                            Padding(
                              padding: const EdgeInsets.only(top: 10, bottom: 6),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 6,
                                children: [
                                  Semantics(
                                    header: true,
                                    child: AppText(widget.title, variant: AppTextVariant.title),
                                  ),
                                  if (widget.subtitle != null)
                                    AppText(widget.subtitle!, variant: AppTextVariant.subtitle),
                                ],
                              ),
                            ),
                            ...widget.children,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StepProgress extends StatelessWidget {
  const _StepProgress({required this.current, required this.total});

  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Langkah $current dari $total',
      child: Row(
        spacing: 8,
        children: [
          for (var i = 0; i < total; i++)
            Expanded(
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  color: i < current ? AppColors.primary : AppColors.blueSoft,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Satu isian: label, kolom, lalu pesan salah di bawahnya.
class FormGroup extends StatelessWidget {
  const FormGroup({super.key, required this.label, required this.children, this.hint, this.error});

  final String label;

  /// Keterangan kecil di sebelah label, misalnya "(opsional)".
  final String? hint;
  final String? error;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text.rich(
            TextSpan(
              text: label,
              children: [
                if (hint != null)
                  TextSpan(
                    text: ' $hint',
                    style: AppFonts.body(15, height: 22, color: AppColors.textSecondary),
                  ),
              ],
            ),
            style: AppFonts.bodyBold(16, height: 22),
          ),
        ),
        ...children,
        if (error != null) FieldError(error!),
      ],
    );
  }
}

class FieldError extends StatelessWidget {
  const FieldError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Row(
          spacing: 5,
          children: [
            const Icon(Feather.alertCircle, size: 13, color: AppColors.red),
            Flexible(
              child: AppText(message, variant: AppTextVariant.caption, color: AppColors.red),
            ),
          ],
        ),
      ),
    );
  }
}

class SecureNote extends StatelessWidget {
  const SecureNote({
    super.key,
    this.text = 'Data dienkripsi secara ketat untuk verifikasi keamanan komunitas Dubidu.',
  });

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        spacing: 12,
        children: [
          const Icon(Mci.shieldCheck, size: 26, color: AppColors.primaryDark),
          Expanded(
            child: AppText(text, style: AppFonts.body(14, height: 19, color: AppColors.textMuted)),
          ),
        ],
      ),
    );
  }
}

/// Kotak centang bergaya aplikasi (hanya gambar; ketukan diurus pembungkusnya).
class CheckMark extends StatelessWidget {
  const CheckMark({super.key, required this.checked});

  final bool checked;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: checked ? AppColors.primary : null,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: checked ? AppColors.primary : AppColors.textMuted, width: 2),
      ),
      child: checked ? const Icon(Feather.check, size: 16, color: Colors.white) : null,
    );
  }
}
