import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/api_errors.dart';
import '../../services/community.dart';
import '../../services/session.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/avatar.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/on_visible.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/tappable.dart';
import 'post_card.dart';
import 'post_composer.dart';
import 'topic_pills.dart';

/// Tab Komunitas, sama untuk semua peran.
class CommunityScreen extends ConsumerStatefulWidget {
  const CommunityScreen({super.key});

  @override
  ConsumerState<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends ConsumerState<CommunityScreen> {
  final _draft = PostDraft();
  final _query = TextEditingController();
  bool _searching = false;
  bool _loadingMore = false;
  String? _topic;

  @override
  void dispose() {
    _draft.dispose();
    _query.dispose();
    super.dispose();
  }

  Future<void> _compose() async {
    if (_topic case final topic?) _draft.topic = topic;
    final posted = await showPostComposer(context, _draft);
    if (!posted || !mounted) return;
    _draft.discard();
    await showAlert(context, 'Postingan berhasil dibagikan', '', kind: AlertKind.success);
  }

  Future<void> _addPhotos() async {
    if (_draft.photosLeft == 0) return _compose();
    if (_topic case final topic?) _draft.topic = topic;
    await _draft.addPhotos(context, ref);
  }

  void _toggleSearch() => setState(() {
    _searching = !_searching;
    _query.clear();
  });

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    try {
      await ref.read(communityProvider.notifier).loadMore();
    } on Exception catch (error) {
      if (mounted) await showAlert(context, 'Belum bisa dimuat', errorMessage(error));
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // akun berganti → tulisan dan pencarian akun sebelumnya tidak ikut terbawa
    ref.listen(sessionProvider.select((session) => session?.id), (_, _) {
      _draft.discard();
      setState(() {
        _searching = false;
        _topic = null;
        _query.clear();
      });
    });
    final community = ref.watch(communityProvider);
    return OnVisible(
      onVisible: () => ref.read(communityProvider.notifier).refresh(),
      child: Stack(
        children: [
          AppScreen(
            title: TabTitle(
              'Komunitas',
              right: Tappable(
                label: _searching ? 'Kembali ke posting' : 'Cari postingan',
                onTap: _toggleSearch,
                borderRadius: BorderRadius.circular(23),
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: AppShadow.button,
                  ),
                  child: CircleAvatar(
                    radius: 23,
                    backgroundColor: AppColors.primary,
                    child: Icon(
                      _searching ? Mci.imagePlus : Feather.search,
                      size: 21,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            pinned: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween(
                    begin: Offset(child.key == const ValueKey(true) ? 0.15 : -0.15, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: KeyedSubtree(
                key: ValueKey(_searching),
                child: _searching ? _buildSearchBar() : _buildComposeBar(),
              ),
            ),
            children: [
              TopicPills(
                selected: _topic,
                onTap: (topic) => setState(() => _topic = _topic == topic ? null : topic),
              ),
              if (community.value case final value?)
                ..._buildPosts(value)
              else
                LoadState(
                  error: community.isLoading ? null : community.error,
                  onRetry: () => ref.invalidate(communityProvider),
                ),
            ],
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 12,
            child: ListenableBuilder(
              listenable: _draft,
              builder: (context, _) => _draft.photos.isEmpty || _searching
                  ? const SizedBox.shrink()
                  : Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: maxContentWidth - 32),
                        child: Material(
                          type: MaterialType.transparency,
                          child: PhotoPeekCard(
                            photos: _draft.photos,
                            onOpen: _compose,
                            onDiscard: _draft.discard,
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildPosts(Community community) {
    final query = _query.text.trim();
    final posts = [
      for (final post in community.posts)
        if (!community.marks.hidden.contains(post.id) &&
            (_topic == null || post.topic == _topic) &&
            '${post.text} ${post.author}'.toLowerCase().contains(query.toLowerCase()))
          post,
    ];
    return [
      for (final post in posts) PostCard(post, key: ValueKey(post.id)),
      if (posts.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: AppText(
            query.isEmpty ? 'Belum ada postingan.' : 'Tidak ada postingan untuk "$query".',
            textAlign: TextAlign.center,
            variant: AppTextVariant.caption,
          ),
        ),
      if (community.nextCursor != null)
        SoftButton(
          title: _loadingMore ? 'Memuat...' : 'Tampilkan postingan sebelumnya',
          onTap: _loadingMore ? null : _loadMore,
        ),
    ];
  }

  Widget _buildComposeBar() {
    final session = ref.watch(sessionProvider);
    return _Bar(
      children: [
        Avatar(name: session?.name ?? '', url: session?.avatarUrl, size: 40, ring: Colors.white),
        Expanded(
          child: Tappable(
            label: 'Tulis postingan',
            onTap: _compose,
            child: _BarField(
              child: ListenableBuilder(
                listenable: _draft,
                builder: (context, _) {
                  final text = _draft.caption.text;
                  return AppText(
                    text.isEmpty ? 'Bagikan sesuatu...' : text.replaceAll('\n', ' '),
                    maxLines: 1,
                    color: text.isEmpty ? AppColors.textSecondary : null,
                  );
                },
              ),
            ),
          ),
        ),
        _BarButton(icon: Mci.imagePlus, label: 'Unggah foto', onTap: _addPhotos),
      ],
    );
  }

  Widget _buildSearchBar() {
    return _Bar(
      children: [
        const SizedBox(width: 40, child: Icon(Feather.search, size: 18, color: Colors.white)),
        Expanded(
          child: _BarField(
            child: TextField(
              controller: _query,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              style: AppFonts.body(15),
              decoration: InputDecoration.collapsed(
                hintText: 'Cari postingan atau nama...',
                hintStyle: AppFonts.body(15, color: AppColors.textSecondary),
              ),
            ),
          ),
        ),
        if (_query.text.isNotEmpty)
          _BarButton(
            icon: Feather.x,
            label: 'Hapus pencarian',
            onTap: () => setState(_query.clear),
          ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 56),
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(28)),
    child: Row(spacing: 10, children: children),
  );
}

class _BarField extends StatelessWidget {
  const _BarField({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 42),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    alignment: Alignment.centerLeft,
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(21)),
    child: child,
  );
}

class _BarButton extends StatelessWidget {
  const _BarButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    label: label,
    onTap: onTap,
    child: CircleAvatar(
      radius: 20,
      backgroundColor: AppColors.primaryDark,
      child: Icon(icon, size: 20, color: Colors.white),
    ),
  );
}
