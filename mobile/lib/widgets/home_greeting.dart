import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../services/session.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';
import 'avatar.dart';
import 'icon_button.dart';
import 'tappable.dart';

/// Sapaan di atas beranda teacher dan psikolog, dengan lonceng dan foto profil.
class HomeGreeting extends ConsumerWidget {
  const HomeGreeting({
    super.key,
    required this.name,
    required this.subtitle,
    required this.verified,
    required this.unread,
    required this.profilePath,
  });

  /// `null` selama datanya dimuat.
  final String? name;
  final String subtitle;
  final bool verified;

  /// Ada notifikasi yang belum dibaca.
  final bool unread;
  final String profilePath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        spacing: 10,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  spacing: 6,
                  children: [
                    Flexible(
                      child: Semantics(
                        header: true,
                        child: Text.rich(
                          TextSpan(
                            text: 'Halo, ',
                            children: [
                              TextSpan(
                                text: name ?? session?.nickname ?? '',
                                style: const TextStyle(color: AppColors.primary),
                              ),
                            ],
                          ),
                          style: AppFonts.heading(28, height: 36),
                        ),
                      ),
                    ),
                    if (verified)
                      const Icon(
                        Mci.checkDecagram,
                        size: 22,
                        color: AppColors.primary,
                        semanticLabel: 'Terverifikasi',
                      ),
                  ],
                ),
                AppText(subtitle, variant: AppTextVariant.caption),
              ],
            ),
          ),
          CircleIconButton(
            icon: Feather.bell,
            label: unread ? 'Notifikasi, ada yang baru' : 'Notifikasi',
            color: AppColors.primary,
            dot: unread,
            onTap: () => context.push('/notifikasi'),
          ),
          Tappable(
            label: 'Profil',
            onTap: () => context.push(profilePath),
            child: Avatar(
              name: session?.name ?? '',
              url: session?.avatarUrl,
              size: 40,
              ring: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
