import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/api_client.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';
import 'dialogs.dart';
import 'image_viewer.dart';
import 'tappable.dart';

/// Pemilih file. Diganti di pengujian.
final filePickerProvider = Provider((ref) => const FilePicker());

class FilePicker {
  const FilePicker();

  Future<XFile?> photo() => ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);

  Future<List<XFile>> photos({required int limit}) async {
    // pemilih banyak foto menolak batas 1
    if (limit == 1) return [?await photo()];
    final files = await ImagePicker().pickMultiImage(imageQuality: 80, limit: limit);
    // sebagian HP mengabaikan batasnya
    return files.take(limit).toList();
  }

  Future<XFile?> pdf() => openFile(
    acceptedTypeGroups: const [
      XTypeGroup(
        label: 'PDF',
        extensions: ['pdf'],
        mimeTypes: ['application/pdf'],
        uniformTypeIdentifiers: ['com.adobe.pdf'],
      ),
    ],
  );
}

/// Kotak unggah foto, atau dokumen PDF bila [document].
class UploadBox extends ConsumerStatefulWidget {
  const UploadBox({
    super.key,
    required this.title,
    required this.icon,
    required this.file,
    required this.onChanged,
    this.document = false,
  });

  final String title;
  final IconData icon;
  final XFile? file;
  final ValueChanged<XFile?> onChanged;
  final bool document;

  @override
  ConsumerState<UploadBox> createState() => _UploadBoxState();
}

class _UploadBoxState extends ConsumerState<UploadBox> {
  Uint8List? _preview;

  @override
  void initState() {
    super.initState();
    _loadPreview();
  }

  @override
  void didUpdateWidget(UploadBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.file != widget.file) _loadPreview();
  }

  Future<void> _loadPreview() async {
    final file = widget.file;
    if (file == null || widget.document) {
      _preview = null;
      return;
    }
    final bytes = await file.readAsBytes();
    if (mounted && widget.file == file) setState(() => _preview = bytes);
  }

  Future<void> _pick() async {
    final picker = ref.read(filePickerProvider);
    final XFile? file;
    try {
      file = widget.document ? await picker.pdf() : await picker.photo();
    } catch (_) {
      if (mounted) {
        await showAlert(
          context,
          'File belum bisa dibuka',
          'Periksa izin akses file untuk Dubidu, lalu coba lagi.',
        );
      }
      return;
    }
    if (file == null) return;
    final size = await file.length();
    if (!mounted) return;
    if (widget.document && mimeTypeOf(file) != 'application/pdf') {
      return showAlert(context, 'Format belum sesuai', 'Unggah dokumen dalam format PDF.');
    }
    if (size > maxUploadBytes) {
      return showAlert(context, 'File terlalu besar', 'Ukuran maksimal file adalah 4 MB.');
    }
    widget.onChanged(file);
  }

  Future<void> _openDocument(XFile file) async {
    var opened = false;
    try {
      opened = kIsWeb
          ? await launchUrl(Uri.parse(file.path))
          : (await OpenFilex.open(file.path)).type == ResultType.done;
    } catch (_) {
      // ditangani di bawah
    }
    if (!opened && mounted) {
      await showAlert(
        context,
        'Dokumen belum bisa dibuka',
        'Dokumen tetap tersimpan dan akan diunggah.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final file = widget.file;
    return Container(
      constraints: BoxConstraints(minHeight: file != null && widget.document ? 0 : 170),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadow.soft,
      ),
      child: file == null
          ? _buildEmpty()
          : Padding(
              padding: const EdgeInsets.all(16),
              child: widget.document ? _buildDocument(file) : _buildPhoto(),
            ),
    );
  }

  Widget _buildEmpty() {
    return Tappable(
      onTap: _pick,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 6,
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: AppColors.primarySoft,
              child: Icon(widget.icon, size: 30, color: AppColors.primaryDark),
            ),
            const SizedBox(height: 4),
            AppText(
              widget.title,
              textAlign: TextAlign.center,
              style: AppFonts.bodyBold(15, height: 22),
            ),
            AppText(
              widget.document ? 'Format PDF, maks 4 MB' : 'Format JPG/PNG, maks 4 MB',
              variant: AppTextVariant.caption,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDocument(XFile file) {
    return Row(
      spacing: 12,
      children: [
        Expanded(
          child: Tappable(
            onTap: () => _openDocument(file),
            child: Row(
              spacing: 12,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.redSoft,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: const Icon(Feather.fileText, size: 24, color: AppColors.red),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        file.name.isEmpty ? 'Dokumen PDF' : file.name,
                        variant: AppTextVariant.label,
                        maxLines: 1,
                      ),
                      const AppText('PDF · ketuk untuk melihat', variant: AppTextVariant.caption),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        _buildRemove(),
      ],
    );
  }

  Widget _buildPhoto() {
    final bytes = _preview;
    return SizedBox(
      height: 160,
      child: Stack(
        children: [
          if (bytes != null)
            Positioned.fill(
              child: Tappable(
                label: 'Lihat foto',
                onTap: () => showImages(context, [MemoryImage(bytes)]),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Image.memory(
                    bytes,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const ColoredBox(
                      color: AppColors.surface,
                      child: Icon(Feather.image, size: 40, color: AppColors.textMuted),
                    ),
                  ),
                ),
              ),
            ),
          Positioned(top: 8, right: 8, child: _buildRemove()),
        ],
      ),
    );
  }

  Widget _buildRemove() {
    return Tappable(
      label: 'Hapus file',
      onTap: () => widget.onChanged(null),
      borderRadius: BorderRadius.circular(18),
      child: const Padding(
        padding: EdgeInsets.all(4),
        child: CircleAvatar(
          radius: 14,
          backgroundColor: Color(0xB322324A),
          child: Icon(Feather.x, size: 16, color: Colors.white),
        ),
      ),
    );
  }
}
