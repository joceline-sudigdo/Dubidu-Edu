import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/community.dart';
import '../../services/api_errors.dart';
import '../../services/community.dart';
import '../../services/session.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/app_text.dart';
import '../../widgets/avatar.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/edge_scroll.dart';
import '../../widgets/image_viewer.dart';
import '../../widgets/looping.dart';
import '../../widgets/photo_picker.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/tappable.dart';
import 'topic_pills.dart';

/// Postingan yang sedang ditulis. Tetap ada saat lembarnya ditutup.
class PostDraft extends ChangeNotifier {
  PostDraft() {
    caption.addListener(notifyListeners);
  }

  final caption = TextEditingController();
  List<PickedPhoto> _photos = const [];
  String _topic = postTopics.first;

  List<PickedPhoto> get photos => _photos;

  String get topic => _topic;
  set topic(String value) {
    _topic = value;
    notifyListeners();
  }

  int get photosLeft => maxPostPhotos - _photos.length;

  Future<void> addPhotos(BuildContext context, WidgetRef ref) async {
    final picked = await pickPhotos(context, ref, limit: photosLeft);
    if (picked.isEmpty || !context.mounted) return;
    _photos = [..._photos, ...picked];
    notifyListeners();
  }

  void removePhoto(PickedPhoto photo) {
    _photos = [
      for (final other in _photos)
        if (other != photo) other,
    ];
    notifyListeners();
  }

  void discard() {
    _photos = const [];
    caption.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    caption.dispose();
    super.dispose();
  }
}

/// Lembar tulis postingan. `true` kalau berhasil dibagikan.
Future<bool> showPostComposer(BuildContext context, PostDraft draft) async =>
    await showAppSheet<bool>(context, (context) => _PostComposer(draft)) ?? false;

class _PostComposer extends ConsumerStatefulWidget {
  const _PostComposer(this.draft);

  final PostDraft draft;

  @override
  ConsumerState<_PostComposer> createState() => _PostComposerState();
}

class _PostComposerState extends ConsumerState<_PostComposer> {
  bool _posting = false;

  Future<void> _publish() async {
    final draft = widget.draft;
    setState(() => _posting = true);
    try {
      await ref
          .read(communityProvider.notifier)
          .publish(
            text: draft.caption.text.trim(),
            topic: draft.topic,
            photos: [for (final photo in draft.photos) photo.file],
          );
      if (mounted) Navigator.of(context).pop(true);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _posting = false);
      await showAlert(context, 'Postingan belum terkirim', errorMessage(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final draft = widget.draft;
    return PopScope(
      canPop: !_posting, // jangan tertutup saat sedang mengunggah
      child: ListenableBuilder(
        listenable: draft,
        builder: (context, _) {
          final length = draft.caption.text.trim().characters.length;
          final valid = length >= minPostLength;
          final images = [for (final photo in draft.photos) photo.image];
          return AppSheet(
            title: 'Buat Postingan',
            footer: PrimaryButton(
              title: _posting ? 'Membagikan...' : 'Bagikan',
              leading: const Icon(Feather.send, size: 20, color: Colors.white),
              onPressed: valid && !_posting ? _publish : null,
            ),
            children: [
              Row(
                spacing: 10,
                children: [
                  Avatar(name: session?.name ?? '', url: session?.avatarUrl, size: 40),
                  Expanded(
                    child: AppText(session?.name ?? '', maxLines: 1, style: AppFonts.bodyBold(15)),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.inputBackground,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: TextField(
                  controller: draft.caption,
                  autofocus: draft.photos.isEmpty,
                  enabled: !_posting,
                  minLines: 4,
                  maxLines: 8,
                  maxLength: maxPostLength,
                  textCapitalization: TextCapitalization.sentences,
                  style: AppFonts.body(15, height: 22),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    isCollapsed: true,
                    counterText: '',
                    hintText: draft.photos.isEmpty
                        ? 'Bagikan cerita, pertanyaan, atau tips...'
                        : 'Tulis caption untuk fotomu...',
                    hintStyle: AppFonts.body(15, height: 22, color: AppColors.placeholder),
                  ),
                ),
              ),
              AppText(
                valid ? '$length karakter' : 'Minimal $minPostLength karakter',
                variant: AppTextVariant.caption,
                textAlign: TextAlign.end,
                color: valid || length == 0 ? null : AppColors.red,
              ),
              EdgeScroll(
                children: [
                  for (final (i, photo) in draft.photos.indexed)
                    _Thumbnail(
                      image: photo.image,
                      number: i + 1,
                      onTap: () => showImages(context, images, index: i),
                      onRemove: _posting ? null : () => draft.removePhoto(photo),
                    ),
                  if (draft.photosLeft > 0)
                    _AddPhoto(
                      count: draft.photos.length,
                      onTap: _posting ? null : () => draft.addPhotos(context, ref),
                    ),
                ],
              ),
              AppText('Topik', style: AppFonts.bodyBold(14)),
              TopicPills(selected: draft.topic, onTap: (topic) => draft.topic = topic),
            ],
          );
        },
      ),
    );
  }
}

const _thumbnailSize = 76.0;

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({
    required this.image,
    required this.number,
    required this.onTap,
    required this.onRemove,
  });

  final ImageProvider image;
  final int number;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: _thumbnailSize,
    child: Stack(
      children: [
        Positioned.fill(
          child: Tappable(
            label: 'Lihat foto $number',
            onTap: onTap,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Image(image: image, fit: BoxFit.cover),
            ),
          ),
        ),
        Positioned(
          top: 0,
          right: 0,
          child: Tappable(
            label: 'Hapus foto $number',
            onTap: onRemove,
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: CircleAvatar(
                radius: 11,
                backgroundColor: Color(0xB322324A),
                child: Icon(Feather.x, size: 12, color: Colors.white),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _AddPhoto extends StatelessWidget {
  const _AddPhoto({required this.count, required this.onTap});

  final int count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    label: 'Tambah foto, $count dari $maxPostPhotos',
    onTap: onTap,
    child: Container(
      width: _thumbnailSize,
      height: _thumbnailSize,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: AppColors.blueMid, width: 1.5),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          spacing: 2,
          children: [
            const Icon(Feather.image, size: 20, color: AppColors.primary),
            AppText('$count/$maxPostPhotos', variant: AppTextVariant.caption),
          ],
        ),
      ),
    ),
  );
}

/// Kartu kecil di atas tab setelah foto dipilih; geser ke atas atau ketuk untuk menulis caption.
class PhotoPeekCard extends StatelessWidget {
  const PhotoPeekCard({
    super.key,
    required this.photos,
    required this.onOpen,
    required this.onDiscard,
  });

  final List<PickedPhoto> photos;
  final VoidCallback onOpen;
  final VoidCallback onDiscard;

  static const _thumb = 44.0;
  static const _step = 26.0;

  @override
  Widget build(BuildContext context) {
    final shown = photos.take(3).toList();
    return GestureDetector(
      onVerticalDragEnd: (details) {
        if ((details.primaryVelocity ?? 0) < -100) onOpen();
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
          boxShadow: AppShadow.clay,
        ),
        padding: const EdgeInsets.fromLTRB(16, 10, 8, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 10,
          children: [
            const SheetHandle(),
            Row(
              children: [
                Expanded(
                  child: Tappable(
                    onTap: onOpen,
                    child: Row(
                      spacing: 12,
                      children: [
                        SizedBox(
                          width: _thumb + _step * (shown.length - 1),
                          height: _thumb,
                          child: Stack(
                            children: [
                              for (final (i, photo) in shown.indexed)
                                Positioned(
                                  left: _step * i,
                                  child: Container(
                                    width: _thumb,
                                    height: _thumb,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: Colors.white, width: 2),
                                      image: DecorationImage(image: photo.image, fit: BoxFit.cover),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 2,
                            children: [
                              AppText(
                                '${photos.length} foto siap dibagikan',
                                style: AppFonts.bodyBold(15),
                              ),
                              Row(
                                spacing: 4,
                                children: [
                                  Looping(
                                    duration: const Duration(milliseconds: 450),
                                    reverse: true,
                                    builder: (context, t, child) => Transform.translate(
                                      offset: Offset(0, -4 * Curves.easeOutQuad.transform(t)),
                                      child: child,
                                    ),
                                    child: const Icon(
                                      Feather.chevronsUp,
                                      size: 18,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const Expanded(
                                    child: AppText(
                                      'Geser ke atas untuk tulis caption',
                                      variant: AppTextVariant.caption,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Tappable(
                  label: 'Batalkan postingan',
                  onTap: onDiscard,
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.inputBackground,
                      child: Icon(Feather.x, size: 18, color: AppColors.textSecondary),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
