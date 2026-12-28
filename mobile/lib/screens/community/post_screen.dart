import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/community.dart';
import '../../router/role_tabs.dart';
import '../../services/api_errors.dart';
import '../../services/community.dart';
import '../../services/content_reports.dart';
import '../../services/session.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/avatar.dart';
import '../../widgets/chat_ui.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/pill.dart';
import '../../widgets/report_content.dart';
import '../../widgets/tappable.dart';
import 'post_card.dart';

/// Satu postingan dengan komentarnya.
class PostScreen extends ConsumerStatefulWidget {
  const PostScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<PostScreen> createState() => _PostScreenState();
}

class _PostScreenState extends ConsumerState<PostScreen> {
  final _text = TextEditingController();
  bool _newestFirst = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _leave() {
    if (!mounted) return;
    if (context.canPop()) return context.pop();
    context.go('${ref.read(sessionProvider)?.role.tabs.prefix ?? ''}/komunitas');
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    _text.clear();
    final root = Navigator.of(context, rootNavigator: true).context;
    try {
      await ref.read(postCommentsProvider(widget.id).notifier).add(text);
    } on Exception catch (error) {
      // tulisannya dikembalikan supaya tidak perlu diketik ulang
      if (mounted && _text.text.isEmpty) _text.text = text;
      if (root.mounted) await showAlert(root, 'Komentar belum terkirim', errorMessage(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    const header = ScreenHeader(title: 'Postingan');
    final community = ref.watch(communityProvider).value;
    final post = community?.post(widget.id);
    if (community == null || post == null) {
      final lookup = ref.watch(postLookupProvider(widget.id));
      return AppScreen(
        header: header,
        children: [
          if (!lookup.isLoading && !lookup.hasError)
            const EmptyState(
              title: 'Postingan tidak ditemukan',
              subtitle: 'Mungkin sudah dihapus oleh penulisnya.',
            )
          else
            LoadState(
              error: lookup.isLoading ? null : lookup.error,
              onRetry: () => ref
                ..invalidate(communityProvider)
                ..invalidate(postLookupProvider(widget.id)),
            ),
        ],
      );
    }

    final comments = ref.watch(postCommentsProvider(widget.id));
    return AppScreen(
      header: header,
      footer: _buildInput(enabled: comments.hasValue),
      children: [
        PostCard(post, detail: true, onGone: _leave),
        if (comments.value case final all?)
          ..._buildComments([
            for (final comment in all)
              if (!community.marks.hiddenComments.contains(comment.id)) comment,
          ])
        else
          LoadState(
            error: comments.isLoading ? null : comments.error,
            onRetry: () => ref.invalidate(postCommentsProvider(widget.id)),
          ),
      ],
    );
  }

  List<Widget> _buildComments(List<PostComment> comments) => [
    Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: AppText(
            'Komentar · ${formatCount(comments.length)}',
            style: AppFonts.heading(17, height: 24),
          ),
        ),
        Tappable(
          onTap: () => setState(() => _newestFirst = !_newestFirst),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                const Icon(Feather.sliders, size: 14, color: AppColors.primary),
                AppText(
                  _newestFirst ? 'Terbaru' : 'Teratas',
                  style: AppFonts.bodyBold(14, color: AppColors.primary),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
    for (final comment in _newestFirst ? comments.reversed : comments)
      _CommentRow(comment, key: ValueKey(comment.id)),
    if (comments.isEmpty)
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: AppText(
          'Belum ada komentar. Jadilah yang pertama memberi dukungan 💙',
          textAlign: TextAlign.center,
          variant: AppTextVariant.caption,
        ),
      ),
  ];

  Widget _buildInput({required bool enabled}) {
    final session = ref.watch(sessionProvider);
    return Row(
      spacing: 10,
      children: [
        Avatar(name: session?.name ?? '', url: session?.avatarUrl, size: 36),
        Expanded(
          child: ChatInput(controller: _text, hint: 'Tulis komentar...'),
        ),
        ListenableBuilder(
          listenable: _text,
          builder: (context, _) => ChatActionButton(
            icon: Feather.send,
            label: 'Kirim komentar',
            size: 44,
            onTap: enabled && _text.text.trim().isNotEmpty ? _send : null,
          ),
        ),
      ],
    );
  }
}

class _CommentRow extends ConsumerStatefulWidget {
  const _CommentRow(this.comment, {super.key});

  final PostComment comment;

  @override
  ConsumerState<_CommentRow> createState() => _CommentRowState();
}

class _CommentRowState extends ConsumerState<_CommentRow> {
  bool _liked = false;

  Future<void> _openMenu() async {
    final comment = widget.comment;
    final chosen = await showOptions(
      context,
      title: 'Komentar',
      options: [
        if (comment.mine)
          // server belum bisa menghapus komentar
          const SheetOption(
            value: true,
            label: 'Sembunyikan komentar',
            sublabel: 'Hanya di HP ini, orang lain masih bisa melihat',
            icon: Feather.eyeOff,
          )
        else
          const SheetOption(
            value: true,
            label: 'Laporkan komentar',
            icon: Feather.flag,
            destructive: true,
          ),
      ],
    );
    if (chosen == null || !mounted) return;
    if (comment.mine) return ref.read(communityProvider.notifier).hideComment(comment.id);
    await reportContent(
      context,
      ref,
      target: ReportTarget.comment,
      id: comment.id,
      reason: 'Komentar tidak pantas',
      title: 'Laporkan komentar?',
      message: 'Tim Dubidu akan meninjau komentar ini.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final comment = widget.comment;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Avatar(name: comment.author, url: comment.avatarUrl, size: 38),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  AppText(comment.author, style: AppFonts.bodyBold(14)),
                  Pill(comment.role, tone: authorTone(comment.role)),
                  AppText('· ${comment.time}', variant: AppTextVariant.caption),
                ],
              ),
              const SizedBox(height: 4),
              AppText(comment.text),
              Tappable(
                label: _liked ? 'Batal suka komentar' : 'Suka komentar',
                onTap: () => setState(() => _liked = !_liked),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 6, 12, 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 4,
                    children: [
                      Icon(_liked ? Mci.heart : Mci.heartOutline, size: 16, color: AppColors.red),
                      AppText(_liked ? '1' : '0', variant: AppTextVariant.caption),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Tappable(
          label: 'Menu komentar',
          onTap: _openMenu,
          child: const Padding(
            padding: EdgeInsets.all(8),
            child: Icon(Feather.moreVertical, size: 18, color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}
