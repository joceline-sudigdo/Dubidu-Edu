import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/community.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/empty_state.dart';
import 'post_card.dart';

/// Memuat halaman-halaman lama sampai semua postingan tersimpan ditemukan.
final _savedLookupProvider = FutureProvider.autoDispose<void>(retry: (_, _) => null, (ref) async {
  final community = await ref.read(communityProvider.future);
  await ref.read(communityProvider.notifier).findAll({...community.marks.saved});
});

class SavedPostsScreen extends ConsumerWidget {
  const SavedPostsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lookup = ref.watch(_savedLookupProvider);
    final posts = ref.watch(communityProvider).value?.savedPosts.toList() ?? const [];
    final loading = lookup.isLoading;
    return AppScreen(
      header: const ScreenHeader(title: 'Postingan Tersimpan'),
      children: [
        if (posts.isNotEmpty)
          AppText('${posts.length} postingan tersimpan', variant: AppTextVariant.caption),
        for (final post in posts) PostCard(post, key: ValueKey(post.id)),
        if (loading || lookup.hasError)
          LoadState(
            error: loading ? null : lookup.error,
            onRetry: () => ref
              ..invalidate(communityProvider)
              ..invalidate(_savedLookupProvider),
          )
        else if (posts.isEmpty)
          const EmptyState(
            title: 'Belum ada postingan tersimpan',
            subtitle: 'Ketuk titik tiga di postingan komunitas lalu pilih Simpan postingan.',
          ),
      ],
    );
  }
}
