import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/chat.dart';
import '../../models/tone.dart';
import '../../services/chat.dart';
import '../../services/session.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/avatar.dart';
import '../../widgets/edge_scroll.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/on_visible.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/tappable.dart';

enum _Filter {
  all('Semua'),
  unread('Belum dibaca'),
  active('Aktif'),
  done('Selesai');

  const _Filter(this.label);

  final String label;

  bool matches(ChatThread thread) => switch (this) {
    all => true,
    unread => thread.unread > 0,
    active => !thread.done,
    done => thread.done,
  };
}

/// Tab Chat, sama untuk semua peran.
class ChatListScreen extends ConsumerStatefulWidget {
  const ChatListScreen({super.key});

  @override
  ConsumerState<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends ConsumerState<ChatListScreen> {
  final _query = TextEditingController();
  _Filter _filter = _Filter.all;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final threads = ref.watch(chatThreadsProvider);
    final role = ref.watch(sessionProvider.select((session) => session?.role));
    final all = threads.value;
    return OnVisible(
      onVisible: () => ref.read(chatThreadsProvider.notifier).refresh(),
      child: AppScreen(
        children: [
          const TabTitle('Chat'),
          if (all == null)
            LoadState(
              error: threads.isLoading ? null : threads.error,
              onRetry: () => ref.invalidate(chatThreadsProvider),
            )
          else if (all.isEmpty)
            _NoChats(role: role ?? UserRole.parent)
          else
            ..._buildList(all, role),
        ],
      ),
    );
  }

  List<Widget> _buildList(List<ChatThread> all, UserRole? role) {
    final query = _query.text.trim().toLowerCase();
    final shown = [
      for (final thread in all)
        if (_filter.matches(thread) &&
            '${thread.name} ${thread.child ?? ''}'.toLowerCase().contains(query))
          thread,
    ];
    return [
      _SearchField(
        controller: _query,
        hint: switch (role) {
          UserRole.teacher => 'Cari orang tua atau nama anak...',
          UserRole.psychologist => 'Cari orang tua atau shadow teacher...',
          _ => 'Cari shadow teacher atau psikolog...',
        },
        onChanged: () => setState(() {}),
      ),
      EdgeScroll(
        children: [
          for (final filter in _Filter.values)
            Pill(
              '${filter.label} (${all.where(filter.matches).length})',
              tone: Tone.blue,
              large: true,
              solid: _filter == filter,
              background: _filter == filter ? null : Colors.white,
              onTap: () => setState(() => _filter = filter),
            ),
        ],
      ),
      if (shown.isEmpty)
        const AppText(
          'Tidak ada percakapan yang cocok.',
          textAlign: TextAlign.center,
          color: AppColors.textSecondary,
        ),
      for (final thread in shown) _ThreadRow(thread, key: ValueKey(thread.id)),
      const _SecureNote(),
    ];
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.hint, required this.onChanged});

  final TextEditingController controller;
  final String hint;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 52),
    padding: const EdgeInsets.symmetric(horizontal: 18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      border: Border.all(color: AppColors.blueMid, width: 1.5),
      boxShadow: AppShadow.soft,
    ),
    child: Row(
      spacing: 12,
      children: [
        const Icon(Feather.search, size: 20, color: AppColors.textSecondary),
        Expanded(
          child: TextField(
            controller: controller,
            onChanged: (_) => onChanged(),
            textInputAction: TextInputAction.search,
            style: AppFonts.body(15),
            decoration: InputDecoration.collapsed(
              hintText: hint,
              hintStyle: AppFonts.body(15, color: AppColors.placeholder),
            ),
          ),
        ),
        if (controller.text.isNotEmpty)
          Tappable(
            label: 'Hapus pencarian',
            onTap: () {
              controller.clear();
              onChanged();
            },
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(Feather.xCircle, size: 18, color: AppColors.textSecondary),
            ),
          ),
      ],
    ),
  );
}

class _ThreadRow extends StatelessWidget {
  const _ThreadRow(this.thread, {super.key});

  final ChatThread thread;

  @override
  Widget build(BuildContext context) {
    return Tappable(
      onTap: () => context.push('/chat/${thread.id}'),
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          spacing: 12,
          children: [
            Avatar(name: thread.name, url: thread.avatarUrl, size: 52),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Row(
                    spacing: 4,
                    children: [
                      Flexible(
                        child: AppText(thread.name, maxLines: 1, style: AppFonts.bodyBold(16)),
                      ),
                      if (thread.verified)
                        const Icon(
                          Mci.checkDecagram,
                          size: 16,
                          color: AppColors.primary,
                          semanticLabel: 'Terverifikasi',
                        ),
                      if (thread.muted)
                        const Icon(
                          Feather.bellOff,
                          size: 13,
                          color: AppColors.textMuted,
                          semanticLabel: 'Notifikasi dibisukan',
                        ),
                    ],
                  ),
                  AppText(
                    thread.subtitle,
                    maxLines: 1,
                    variant: AppTextVariant.caption,
                    color: AppColors.primary,
                  ),
                  AppText(
                    thread.preview.isEmpty ? 'Belum ada pesan' : thread.preview,
                    maxLines: 1,
                    variant: AppTextVariant.caption,
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 6,
              children: [
                AppText(thread.time, variant: AppTextVariant.caption),
                if (thread.unread > 0)
                  Container(
                    constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.red,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: AppText(
                      '${thread.unread}',
                      textAlign: TextAlign.center,
                      style: AppFonts.bodyBold(12, color: Colors.white),
                    ),
                  ),
                if (thread.done) const Pill('Selesai'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SecureNote extends StatelessWidget {
  const _SecureNote();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Row(
      spacing: 12,
      children: [
        const Icon(Mci.shieldCheck, size: 26, color: AppColors.primaryDark),
        Expanded(
          child: AppText(
            'Percakapan dilindungi enkripsi privasi keluarga & profesional resmi Dubidu.',
            style: AppFonts.body(14, height: 19, color: AppColors.textSecondary),
          ),
        ),
      ],
    ),
  );
}

class _NoChats extends StatelessWidget {
  const _NoChats({required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final (text, action) = switch (role) {
      UserRole.parent => (
        'Mulai cari shadow teacher yang cocok untuk si kecil dan kirim pesan pertama.',
        (label: 'Cari shadow teacher', path: '/cari-teacher'),
      ),
      UserRole.teacher => (
        'Mulai cari anak yang membutuhkan bantuan dan ajukan diri untuk memulai percakapan pertama.',
        (label: 'Cari anak', path: '/teacher/cari-anak'),
      ),
      UserRole.psychologist => (
        'Percakapan dengan orang tua dan shadow teacher akan muncul setelah ada booking konsultasi.',
        null,
      ),
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 40, 12, 0),
      child: Column(
        spacing: 12,
        children: [
          Container(
            width: 220,
            height: 200,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              boxShadow: AppShadow.clay,
            ),
            child: Center(child: Image.asset('assets/images/mascot/wait.png', width: 170)),
          ),
          const SizedBox(height: 4),
          AppText(
            'Belum Ada Percakapan',
            textAlign: TextAlign.center,
            style: AppFonts.heading(24, height: 32),
          ),
          AppText(text, textAlign: TextAlign.center, color: AppColors.textSecondary),
          const SizedBox(height: 4),
          if (action != null)
            PrimaryButton(
              title: action.label,
              leading: const Icon(Feather.search, size: 20, color: Colors.white),
              onPressed: () => context.push(action.path),
            ),
        ],
      ),
    );
  }
}
