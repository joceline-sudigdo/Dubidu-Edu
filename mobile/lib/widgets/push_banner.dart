import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../services/push.dart';
import '../services/push_messenger.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';
import 'tappable.dart';

/// Notifikasi yang datang saat aplikasi dibuka, tampil beberapa detik di atas layar mana pun.
class PushBannerHost extends ConsumerStatefulWidget {
  const PushBannerHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<PushBannerHost> createState() => _PushBannerHostState();
}

class _PushBannerHostState extends ConsumerState<PushBannerHost> {
  static const _duration = Duration(seconds: 5);

  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _hide() => ref.read(pushBannerProvider.notifier).hide();

  @override
  Widget build(BuildContext context) {
    ref.listen(pushBannerProvider, (_, message) {
      _timer?.cancel();
      if (message != null) _timer = Timer(_duration, _hide);
    });
    final message = ref.watch(pushBannerProvider);
    return Stack(
      children: [
        widget.child,
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 250),
            transitionBuilder: (child, animation) => SlideTransition(
              position: animation.drive(Tween(begin: const Offset(0, -1), end: Offset.zero)),
              child: child,
            ),
            child: message == null
                ? const SizedBox.shrink()
                : _Banner(
                    message,
                    key: ObjectKey(message),
                    onTap: () {
                      _hide();
                      ref.read(pushProvider).open(message);
                    },
                    onClose: _hide,
                  ),
          ),
        ),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner(this.message, {super.key, required this.onTap, required this.onClose});

  final PushMessage message;
  final VoidCallback onTap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Semantics(
        liveRegion: true,
        child: Material(
          color: Colors.white,
          elevation: 8,
          shadowColor: AppColors.shadow,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Row(
            children: [
              Expanded(
                child: Tappable(
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 0, 12),
                    child: Row(
                      spacing: 12,
                      children: [
                        const CircleAvatar(
                          radius: 19,
                          backgroundColor: AppColors.primarySoft,
                          child: Icon(Feather.bell, size: 18, color: AppColors.primary),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText(message.title, maxLines: 1, style: AppFonts.bodyBold(15)),
                              if (message.body.isNotEmpty)
                                AppText(message.body, maxLines: 2, variant: AppTextVariant.caption),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Tappable(
                label: 'Tutup notifikasi',
                onTap: onClose,
                child: const Padding(
                  padding: EdgeInsets.all(14),
                  child: Icon(Feather.x, size: 18, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
