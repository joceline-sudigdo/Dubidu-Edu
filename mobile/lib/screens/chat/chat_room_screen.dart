import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/chat.dart';
import '../../models/tone.dart';
import '../../services/api_errors.dart';
import '../../services/chat.dart';
import '../../services/consult_sessions.dart';
import '../../services/content_reports.dart';
import '../../services/engagements.dart';
import '../../services/session.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/chat_ui.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/icon_button.dart';
import '../../widgets/image_viewer.dart';
import '../../widgets/photo_picker.dart';
import '../../widgets/pill.dart';
import '../../widgets/tappable.dart';
import '../../widgets/report_content.dart';
import 'schedule_composer.dart';

const _emojis = [
  '😊', '😄', '🥰', '🙏', '👍', '👏', '🤗', '😅', '😢', //
  '😮', '❤️', '💪', '🎉', '✨', '🌟', '📚', '🧸', '🍎',
];

const _rescheduleSlots = [
  'Senin, 08:00 - 11:00',
  'Rabu, 13:00 - 16:00',
  'Jumat, 08:00 - 11:00',
  'Sabtu, 09:00 - 12:00',
];

enum _MenuAction { profile, contract, mute, report, clear }

enum _Attachment { schedule, photo }

/// Ruang chat dengan satu orang.
class ChatRoomScreen extends ConsumerStatefulWidget {
  const ChatRoomScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends ConsumerState<ChatRoomScreen> {
  static const _pollEvery = Duration(seconds: 4);

  final _text = TextEditingController();
  final _scroll = ScrollController();
  late final Timer _timer;
  bool _emojiOpen = false;
  bool _visible = true;

  ChatRoom get _room => ref.read(chatRoomProvider(widget.id).notifier);

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_pollEvery, (_) {
      // hanya saat benar-benar dilihat, karena pesan baru langsung ditandai sudah dibaca
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      if (_visible && (lifecycle == null || lifecycle == AppLifecycleState.resumed)) _room.poll();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.valuesOf(context).enabled;
  }

  @override
  void dispose() {
    _timer.cancel();
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send(MessageContent content) async {
    // tetap bisa memberi tahu walau ruang chat sudah ditutup saat gagalnya diketahui
    final root = Navigator.of(context, rootNavigator: true).context;
    if (_scroll.hasClients) _scroll.jumpTo(0);
    try {
      await _room.send(content);
    } on Exception catch (error) {
      // tulisannya dikembalikan supaya tidak perlu diketik ulang
      if (content case TextContent(:final text) when mounted && _text.text.isEmpty) {
        _text.text = text;
      }
      if (root.mounted) await showAlert(root, 'Pesan belum terkirim', errorMessage(error));
    }
  }

  void _sendText() {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    _text.clear();
    _send(TextContent(text));
  }

  Future<void> _attach({required bool canOffer}) async {
    // hanya shadow teacher yang bisa menawarkan jadwal
    final choice = canOffer
        ? await showOptions(
            context,
            title: 'Lampirkan',
            options: const [
              SheetOption(
                value: _Attachment.schedule,
                label: 'Tawaran jadwal sesi',
                icon: Feather.calendar,
              ),
              SheetOption(
                value: _Attachment.photo,
                label: 'Gambar dari galeri',
                icon: Feather.image,
              ),
            ],
          )
        : _Attachment.photo;
    if (!mounted) return;
    switch (choice) {
      case _Attachment.schedule:
        final offer = await showScheduleComposer(context);
        if (offer != null && mounted) await _send(ScheduleContent(offer));
      case _Attachment.photo:
        final photos = await pickPhotos(context, ref);
        if (photos.isEmpty || !mounted) return;
        await _send(ImageContent(photos.first.image, file: photos.first.file));
      case null:
        break;
    }
  }

  Future<void> _openMenu(ChatThread thread, UserRole? role) async {
    final engagement = ref
        .read(engagementsProvider)
        .value
        ?.where((engagement) => engagement.chatId == thread.id)
        .firstOrNull;
    final contractId = engagement?.id;
    final profile = switch (role) {
      UserRole.parent =>
        thread.withPsychologist ? '/konsultasi' : '/profil-teacher/${thread.partnerId}',
      UserRole.teacher when engagement != null => '/teacher/anak/${engagement.childId}',
      UserRole.psychologist => switch (ref
          .read(consultSessionsProvider)
          .value
          ?.where((session) => session.parentId == thread.partnerId)
          .firstOrNull) {
        final session? => '/psikolog/konsultasi/${session.id}',
        null => null,
      },
      _ => null,
    };
    final action = await showOptions(
      context,
      title: thread.name,
      options: [
        if (profile != null)
          SheetOption(
            value: _MenuAction.profile,
            label: switch (role) {
              UserRole.teacher => 'Lihat profil anak',
              UserRole.psychologist => 'Lihat konsultasi',
              _ => 'Lihat profil',
            },
            icon: role == UserRole.psychologist ? Feather.calendar : Feather.user,
          ),
        if (contractId != null)
          const SheetOption(
            value: _MenuAction.contract,
            label: 'Detail kontrak',
            icon: Feather.fileText,
          ),
        SheetOption(
          value: _MenuAction.mute,
          label: thread.muted ? 'Aktifkan notifikasi' : 'Bisukan notifikasi',
          icon: thread.muted ? Feather.bell : Feather.bellOff,
        ),
        const SheetOption(
          value: _MenuAction.report,
          label: 'Laporkan',
          icon: Feather.flag,
          destructive: true,
        ),
        const SheetOption(
          value: _MenuAction.clear,
          label: 'Hapus percakapan',
          icon: Feather.trash2,
          destructive: true,
        ),
      ],
    );
    if (!mounted) return;
    switch (action) {
      case _MenuAction.profile:
        await context.push(profile!);
      case _MenuAction.contract:
        await context.push('/kontrak/$contractId');
      case _MenuAction.mute:
        await _toggleMute(thread);
      case _MenuAction.report:
        await reportContent(
          context,
          ref,
          target: ReportTarget.conversation,
          id: thread.id,
          reason: 'Perilaku tidak pantas di chat',
          title: 'Laporkan percakapan?',
          message: 'Tim Dubidu akan meninjau laporanmu tanpa membuka isi chat.',
        );
      case _MenuAction.clear:
        final yes = await showConfirm(
          context,
          'Hapus percakapan?',
          'Semua pesan di percakapan ini akan dihapus dari HP ini. '
              '${firstName(thread.name)} masih bisa melihatnya.',
          confirm: 'Hapus',
          destructive: true,
        );
        if (yes) _room.clear();
      case null:
        break;
    }
  }

  Future<void> _toggleMute(ChatThread thread) async {
    final muted = !thread.muted;
    try {
      await ref.read(chatThreadsProvider.notifier).setMuted(thread.id, muted);
      if (!mounted) return;
      await showAlert(
        context,
        muted ? 'Notifikasi dibisukan' : 'Notifikasi diaktifkan',
        muted ? 'Pesan baru tetap masuk, hanya tanpa notifikasi di HP.' : '',
      );
    } on Exception catch (error) {
      if (mounted) {
        await showAlert(context, 'Pengaturan chat belum tersimpan', errorMessage(error));
      }
    }
  }

  Future<void> _reschedule() async {
    final slot = await showOptions(
      context,
      title: 'Usulkan jadwal lain',
      options: [
        for (final slot in _rescheduleSlots)
          SheetOption(value: slot, label: slot, icon: Feather.calendar),
      ],
    );
    if (slot == null || !mounted) return;
    await _send(TextContent('Kak, apakah jadwalnya bisa dipindah ke $slot? 🙏'));
  }

  @override
  Widget build(BuildContext context) {
    final room = ref.watch(chatRoomProvider(widget.id));
    final thread = ref
        .watch(chatThreadsProvider)
        .value
        ?.where((thread) => thread.id == widget.id)
        .firstOrNull;
    final messages = room.value;
    if (messages == null || thread == null) {
      final error = room.isLoading ? null : room.error;
      return AppScreen(
        header: const ScreenHeader(title: 'Chat'),
        children: [
          if (error is ApiException && (error.status == 404 || error.status == 403))
            const EmptyState(title: 'Percakapan tidak ditemukan')
          else
            LoadState(
              error: error,
              onRetry: () => ref
                ..invalidate(chatThreadsProvider)
                ..invalidate(chatRoomProvider(widget.id)),
            ),
        ],
      );
    }

    final role = ref.watch(sessionProvider.select((session) => session?.role));
    // dipakai menu "Detail kontrak" dan "Lihat konsultasi"
    ref.watch(role == UserRole.psychologist ? consultSessionsProvider : engagementsProvider);
    return ChatLayout(
      controller: _scroll,
      spacing: 14,
      header: ChatHeader(
        name: thread.name,
        badge: thread.verified
            ? const Icon(
                Mci.checkDecagram,
                size: 18,
                color: AppColors.primary,
                semanticLabel: 'Terverifikasi',
              )
            : null,
        status: AppText(thread.subtitle, maxLines: 1, variant: AppTextVariant.caption),
        action: CircleIconButton(
          icon: Feather.moreVertical,
          label: 'Menu lainnya',
          background: AppColors.surface,
          onTap: () => _openMenu(thread, role),
        ),
      ),
      messages: [
        _SecureLine(thread),
        for (final (i, message) in messages.indexed) ...[
          if (i == 0 || !DateUtils.isSameDay(messages[i - 1].sentAt, message.sentAt))
            _DayChip(relativeDay(message.sentAt)),
          switch (message.content) {
            TextContent(:final text) => _WithTime(
              message,
              child: ChatBubble.text(text, mine: message.mine),
            ),
            ImageContent(:final image) => _WithTime(message, child: _Photo(image, message.mine)),
            final ScheduleContent content => _WithTime(
              message,
              fill: true,
              child: _ScheduleCard(
                content.offer,
                mine: message.mine,
                approved: content.isApproved(message, messages),
                onApprove: () => _send(TextContent(content.approval)),
                onReschedule: _reschedule,
              ),
            ),
          },
        ],
      ],
      composer: _buildComposer(canOffer: role == UserRole.teacher),
    );
  }

  Widget _buildComposer({required bool canOffer}) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            spacing: 10,
            children: [
              Expanded(
                child: ChatInput(
                  controller: _text,
                  hint: 'Tulis pesan...',
                  onTap: () => setState(() => _emojiOpen = false),
                  leading: _InputIcon(
                    Feather.paperclip,
                    label: 'Lampirkan',
                    onTap: () => _attach(canOffer: canOffer),
                  ),
                  trailing: _InputIcon(
                    Feather.smile,
                    label: 'Pilih emoji',
                    active: _emojiOpen,
                    onTap: () {
                      FocusScope.of(context).unfocus();
                      setState(() => _emojiOpen = !_emojiOpen);
                    },
                  ),
                ),
              ),
              ListenableBuilder(
                listenable: _text,
                builder: (context, _) => ChatActionButton(
                  icon: Feather.send,
                  label: 'Kirim',
                  onTap: _text.text.trim().isEmpty ? null : _sendText,
                ),
              ),
            ],
          ),
        ),
        if (_emojiOpen)
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            crossAxisCount: 9,
            children: [
              for (final emoji in _emojis)
                Tappable(
                  onTap: () => _text.text += emoji,
                  child: Center(
                    child: Text(
                      emoji,
                      textScaler: TextScaler.noScaling,
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _InputIcon extends StatelessWidget {
  const _InputIcon(this.icon, {required this.label, required this.onTap, this.active = false});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) => Tappable(
    label: label,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Icon(icon, size: 20, color: active ? AppColors.primary : AppColors.textSecondary),
    ),
  );
}

class _SecureLine extends StatelessWidget {
  const _SecureLine(this.thread);

  final ChatThread thread;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: Row(
      spacing: 10,
      children: [
        const Icon(Feather.lock, size: 16, color: AppColors.textSecondary),
        Expanded(
          child: Text.rich(
            TextSpan(
              text: 'Kamu terhubung secara aman dengan ',
              children: [
                TextSpan(text: firstName(thread.name), style: AppFonts.bodyBold(13)),
                if (thread.child case final child?) TextSpan(text: ' untuk $child'),
              ],
            ),
            style: AppFonts.body(13, height: 18, color: AppColors.textSecondary),
          ),
        ),
      ],
    ),
  );
}

class _DayChip extends StatelessWidget {
  const _DayChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.border),
      ),
      child: AppText(label, style: AppFonts.bodyBold(13, color: AppColors.textSecondary)),
    ),
  );
}

/// Pesan dengan jam di bawahnya; pesan saya ditambah centang (biru = sudah dibaca).
class _WithTime extends StatelessWidget {
  const _WithTime(this.message, {required this.child, this.fill = false});

  final ChatMessage message;
  final Widget child;
  final bool fill;

  @override
  Widget build(BuildContext context) {
    final mine = message.mine;
    return MessageAlign(
      mine: mine,
      fill: fill,
      child: Column(
        crossAxisAlignment: fill
            ? CrossAxisAlignment.stretch
            : mine
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        spacing: 4,
        children: [
          child,
          Row(
            mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
            spacing: 4,
            children: [
              AppText(formatTime(message.sentAt), variant: AppTextVariant.caption),
              if (mine)
                Icon(
                  Mci.checkAll,
                  size: 16,
                  color: message.read ? AppColors.primary : AppColors.textMuted,
                  semanticLabel: message.read ? 'Dibaca' : 'Terkirim',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo(this.image, this.mine);

  final ImageProvider image;
  final bool mine;

  @override
  Widget build(BuildContext context) => Tappable(
    label: 'Lihat gambar',
    borderRadius: ChatBubble.radius(mine: mine),
    onTap: () => showImages(context, [image]),
    child: ClipRRect(
      borderRadius: ChatBubble.radius(mine: mine),
      child: ColoredBox(
        color: AppColors.primarySoft,
        child: Image(
          image: image,
          width: 220,
          height: 220,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => const SizedBox.square(
            dimension: 220,
            child: Icon(Feather.image, size: 40, color: AppColors.textMuted),
          ),
        ),
      ),
    ),
  );
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard(
    this.offer, {
    required this.mine,
    required this.approved,
    required this.onApprove,
    required this.onReschedule,
  });

  final SessionOffer offer;
  final bool mine;
  final bool approved;
  final VoidCallback onApprove;
  final VoidCallback onReschedule;

  @override
  Widget build(BuildContext context) {
    Widget row(IconData icon, String text) => Row(
      spacing: 10,
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        Expanded(child: AppText(text)),
      ],
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.yellow, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            spacing: 10,
            children: [
              const CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.yellowSoft,
                child: Icon(Feather.calendar, size: 20, color: AppColors.yellowDark),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      'TAWARAN JADWAL',
                      style: AppFonts.bodyBold(
                        11,
                        color: AppColors.yellowDark,
                      ).copyWith(letterSpacing: 0.5),
                    ),
                    AppText(offer.title, style: AppFonts.bodyBold(15)),
                  ],
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: Pill(
              approved
                  ? 'Disetujui'
                  : mine
                  ? 'Menunggu persetujuan orang tua'
                  : 'Siap Konfirmasi',
              tone: approved
                  ? Tone.green
                  : mine
                  ? Tone.yellow
                  : Tone.blue,
              icon: approved ? Feather.checkCircle : Feather.clock,
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          row(Feather.calendar, offer.date),
          row(Feather.clock, offer.hours),
          row(Feather.mapPin, offer.place),
          if (!approved && !mine)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                spacing: 10,
                children: [
                  Expanded(child: _CardButton('Setujui Sesi Ini', filled: true, onTap: onApprove)),
                  _CardButton('Ubah', onTap: onReschedule),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CardButton extends StatelessWidget {
  const _CardButton(this.label, {required this.onTap, this.filled = false});

  final String label;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
    borderRadius: BorderRadius.circular(AppRadius.pill),
    child: Container(
      height: 44,
      alignment: filled ? Alignment.center : null,
      padding: EdgeInsets.symmetric(horizontal: filled ? 12 : 20),
      decoration: BoxDecoration(
        color: filled ? AppColors.primary : AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: AppText(
          label,
          style: AppFonts.bodyBold(15, color: filled ? Colors.white : AppColors.primary),
        ),
      ),
    ),
  );
}
