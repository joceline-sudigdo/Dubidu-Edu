import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/community.dart';
import '../../services/api_errors.dart';
import '../../services/community.dart';
import '../../services/content_reports.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_text.dart';
import '../../widgets/avatar.dart';
import '../../widgets/chat_icon.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/pill.dart';
import '../../widgets/report_content.dart';
import '../../widgets/tappable.dart';
import 'photo_carousel.dart';
import 'share_post.dart';

enum _MenuAction { save, share, hide, delete, report }

class PostCard extends ConsumerWidget {
  const PostCard(this.post, {super.key, this.detail = false, this.onGone});

  final CommunityPost post;

  /// Di halaman postingannya sendiri: tulisan tampil penuh dan kartu tidak bisa diketuk.
  final bool detail;

  /// Dipanggil setelah postingan dihapus atau disembunyikan.
  final VoidCallback? onGone;

  void _open(BuildContext context) => context.push('/postingan/${post.id}');

  Future<void> _toggleLike(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(communityProvider.notifier).toggleLike(post);
    } on Exception catch (error) {
      if (context.mounted) {
        await showAlert(
          context,
          post.liked ? 'Suka belum dibatalkan' : 'Gagal menyukai postingan',
          errorMessage(error),
        );
      }
    }
  }

  Future<void> _openMenu(BuildContext context, WidgetRef ref) async {
    final community = ref.read(communityProvider.notifier);
    final saved = ref.read(communityProvider).value?.marks.saved.contains(post.id) ?? false;
    final action = await showOptions(
      context,
      title: 'Postingan',
      options: [
        SheetOption(
          value: _MenuAction.save,
          label: saved ? 'Hapus dari tersimpan' : 'Simpan postingan',
          icon: Feather.bookmark,
        ),
        const SheetOption(value: _MenuAction.share, label: 'Bagikan', icon: Feather.share2),
        if (post.mine)
          const SheetOption(
            value: _MenuAction.delete,
            label: 'Hapus postingan',
            icon: Feather.trash2,
            destructive: true,
          )
        else ...[
          const SheetOption(value: _MenuAction.hide, label: 'Sembunyikan', icon: Feather.eyeOff),
          const SheetOption(
            value: _MenuAction.report,
            label: 'Laporkan',
            icon: Feather.flag,
            destructive: true,
          ),
        ],
      ],
    );
    if (!context.mounted) return;
    switch (action) {
      case _MenuAction.save:
        final on = community.toggleSave(post.id);
        await showAlert(
          context,
          on ? 'Postingan tersimpan' : 'Dihapus dari tersimpan',
          on ? 'Lihat lagi kapan saja di Profil > Postingan Tersimpan.' : '',
        );
      case _MenuAction.share:
        await sharePost(post);
      case _MenuAction.hide:
        community.hidePost(post.id);
        onGone?.call();
      case _MenuAction.delete:
        await _delete(context, community);
      case _MenuAction.report:
        await reportContent(
          context,
          ref,
          target: ReportTarget.post,
          id: post.id,
          reason: 'Konten tidak pantas',
          title: 'Laporkan postingan?',
          message: 'Tim Dubidu akan meninjau postingan ini.',
        );
      case null:
        break;
    }
  }

  Future<void> _delete(BuildContext context, CommunityNotifier community) async {
    final yes = await showConfirm(
      context,
      'Hapus postingan?',
      'Postingan akan hilang dari komunitas.',
      confirm: 'Hapus',
      destructive: true,
    );
    if (!yes) return;
    // kartunya hilang begitu terhapus, jadi pemberitahuan memakai layar induknya
    final root = context.mounted ? Navigator.of(context, rootNavigator: true).context : null;
    try {
      await community.deletePost(post.id);
      onGone?.call();
    } on Exception catch (error) {
      if (root != null && root.mounted) {
        await showAlert(root, 'Gagal menghapus postingan', errorMessage(error));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // tombol dan foto punya ketukannya sendiri, jadi hanya kepala dan tulisan yang membuka halaman
    Widget opens(Widget child) => detail
        ? child
        : Tappable(borderRadius: BorderRadius.zero, onTap: () => _open(context), child: child);
    return ClayCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            children: [
              Expanded(
                child: opens(
                  Row(
                    spacing: 12,
                    children: [
                      Avatar(name: post.author, url: post.avatarUrl, size: 42),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // nama panjang: perannya turun ke baris berikutnya
                            Wrap(
                              spacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                AppText(
                                  post.author,
                                  maxLines: 1,
                                  style: AppFonts.heading(16, height: 22),
                                ),
                                Pill(post.role, tone: authorTone(post.role)),
                              ],
                            ),
                            AppText(post.time, variant: AppTextVariant.caption),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Tappable(
                label: 'Menu postingan',
                onTap: () => _openMenu(context, ref),
                child: const Padding(
                  padding: EdgeInsets.all(10),
                  child: Icon(Feather.moreHorizontal, size: 22, color: AppColors.primary),
                ),
              ),
            ],
          ),
          if (post.text.isNotEmpty)
            opens(
              AppText(post.text, maxLines: detail ? null : 5, style: AppFonts.body(15, height: 23)),
            ),
          if (post.photos.isNotEmpty)
            PhotoCarousel(photos: post.photos, height: detail ? 280 : 200),
          const Divider(height: 1, color: AppColors.border),
          Row(
            spacing: 10,
            children: [
              Expanded(
                child: _Action(
                  icon: Icon(
                    post.liked ? Mci.heart : Mci.heartOutline,
                    size: 18,
                    color: AppColors.red,
                  ),
                  text: '${formatCount(post.likes)} Suka',
                  color: AppColors.red,
                  background: post.liked ? AppColors.redSoft : null,
                  label: '${post.liked ? 'Batal suka' : 'Suka'}, ${post.likes} suka',
                  onTap: () => _toggleLike(context, ref),
                ),
              ),
              Expanded(
                child: _Action(
                  icon: const ChatIcon(size: 17, color: AppColors.primary),
                  text: '${formatCount(post.comments)} Komentar',
                  color: AppColors.primary,
                  onTap: detail ? null : () => _open(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.text,
    required this.color,
    required this.onTap,
    this.background,
    this.label,
  });

  final Widget icon;
  final String text;
  final Color color;
  final Color? background;
  final String? label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 6,
        children: [
          icon,
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: AppText(text, style: AppFonts.body(14, color: color)),
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return box;
    return Tappable(
      label: label,
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: box,
    );
  }
}
