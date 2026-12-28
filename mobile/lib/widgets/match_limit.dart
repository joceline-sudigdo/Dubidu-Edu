import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../services/matching.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';
import 'primary_button.dart';
import 'tappable.dart';

/// Jatah skip hari ini habis: hitung mundur sampai tengah malam dan tawaran Dubidu Plus.
class MatchLimit extends StatefulWidget {
  const MatchLimit({super.key, required this.noun, required this.onShowLast, this.onResetDemo});

  /// "teacher" atau "anak".
  final String noun;
  final VoidCallback onShowLast;

  /// Khusus akun demo.
  final VoidCallback? onResetDemo;

  @override
  State<MatchLimit> createState() => _MatchLimitState();
}

class _MatchLimitState extends State<MatchLimit> {
  late final Timer _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  static String _untilMidnight() {
    final now = DateTime.now();
    final left = DateTime(now.year, now.month, now.day + 1).difference(now);
    String pad(int value) => value.toString().padLeft(2, '0');
    return '${pad(left.inHours)}:${pad(left.inMinutes % 60)}:${pad(left.inSeconds % 60)}';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        spacing: 12,
        children: [
          Container(
            width: 220,
            height: 220,
            margin: const EdgeInsets.only(bottom: 16),
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
              boxShadow: AppShadow.clay,
            ),
            child: Image.asset('assets/images/mascot/sleep.png', width: 170, height: 140),
          ),
          AppText(
            'Sudah lihat $maxSkips ${widget.noun} hari ini!',
            textAlign: TextAlign.center,
            style: AppFonts.heading(28, height: 38),
          ),
          AppText(
            '${widget.noun == 'anak' ? 'Anak' : 'Guru'} baru akan muncul dalam:',
            color: AppColors.textSecondary,
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              boxShadow: AppShadow.soft,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 10,
              children: [
                const Icon(Feather.clock, size: 22, color: AppColors.textSecondary),
                AppText(_untilMidnight(), style: AppFonts.heading(32, height: 42)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _buildPlus(context),
          _Link('Lihat $maxSkips ${widget.noun} terakhir', onTap: widget.onShowLast),
          if (widget.onResetDemo case final reset?)
            _Link('Ulang demo skip', icon: Feather.rotateCcw, onTap: reset),
          _Link(
            'Kembali ke Beranda',
            onTap: () => context.go(widget.noun == 'anak' ? '/teacher/beranda' : '/beranda'),
          ),
        ],
      ),
    );
  }

  Widget _buildPlus(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.blueSoft,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.blueMid),
        boxShadow: AppShadow.clay,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  const Icon(Mci.crown, size: 16, color: AppColors.primary),
                  AppText(
                    'UPGRADE KE PLUS',
                    style: AppFonts.bodyBold(
                      14,
                      color: AppColors.primaryDark,
                    ).copyWith(letterSpacing: 0.5),
                  ),
                ],
              ),
            ),
          ),
          AppText(
            'Skip tanpa batas, kapan saja & hubungi lebih dari 1 ${widget.noun}',
            textAlign: TextAlign.center,
            color: AppColors.primaryDark,
          ),
          PrimaryButton(title: 'Skip Lebih Banyak', onPressed: () => context.push('/plus')),
        ],
      ),
    );
  }
}

class _Link extends StatelessWidget {
  const _Link(this.label, {required this.onTap, this.icon});

  final String label;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Tappable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            if (icon != null) Icon(icon, size: 16, color: AppColors.primary),
            Flexible(child: AppText(label, variant: AppTextVariant.link)),
          ],
        ),
      ),
    );
  }
}
