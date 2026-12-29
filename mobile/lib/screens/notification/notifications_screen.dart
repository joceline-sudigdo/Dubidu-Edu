import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/notification.dart';
import '../../models/tone.dart';
import '../../router/open_link.dart';
import '../../services/notifications.dart';
import '../../services/session.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/edge_scroll.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/icon_button.dart';
import '../../widgets/pill.dart';

enum _Filter {
  all('Semua'),
  chat('Chat'),
  booking('Booking'),
  laporan('Laporan');

  const _Filter(this.label);

  final String label;
}

/// Ikon yang dikirim server.
const _icons = {
  'account-heart': Mci.accountHeart,
  'account-voice': Mci.accountVoice,
  'alert-circle': Mci.alertCircle,
  'bank-check': Mci.bankCheck,
  'bank-remove': Mci.bankRemove,
  'bank-transfer-out': Mci.bankTransferOut,
  'calendar-check': Mci.calendarCheck,
  'calendar-month': Mci.calendarMonth,
  'cash': Mci.cash,
  'cash-check': Mci.cashCheck,
  'check-circle': Mci.checkCircle,
  'check-decagram': Mci.checkDecagram,
  'clipboard-check': Mci.clipboardCheck,
  'close-circle': Mci.closeCircle,
  'eye-off': Mci.eyeOff,
  'file-document': Mci.fileDocument,
  'file-document-edit': Mci.fileDocumentEdit,
  'flag': Mci.flag,
  'gift': Mci.gift,
  'handshake': Mci.handshake,
  'heart': Mci.heart,
  'help-circle': Mci.helpCircle,
  'message-text': Mci.messageText,
  'star-four-points': Mci.starFourPoints,
  'timer-sand': Mci.timerSand,
};

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  _Filter _filter = _Filter.all;

  void _open(AppNotification notification) {
    ref.read(notificationsProvider.notifier).markRead(notification);
    final role = ref.read(sessionProvider)?.role;
    if (notification.link case final link? when role != null) {
      openLink(GoRouter.of(context), link, role);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(notificationsProvider);
    final all = async.value;
    final unread = all?.where((notification) => notification.unread).length ?? 0;
    return AppScreen(
      header: ScreenHeader(
        title: 'Notifikasi',
        right: unread == 0
            ? null
            : CircleIconButton(
                icon: Mci.checkAll,
                label: 'Tandai semua dibaca',
                color: AppColors.primary,
                onTap: () => ref.read(notificationsProvider.notifier).markAllRead(),
              ),
      ),
      children: all == null
          ? [
              LoadState(
                error: async.isLoading ? null : async.error,
                onRetry: () => ref.invalidate(notificationsProvider),
              ),
            ]
          : _buildList([
              for (final notification in all)
                if (_filter == _Filter.all || notification.category == _filter.name) notification,
            ], unread),
    );
  }

  List<Widget> _buildList(List<AppNotification> shown, int unread) => [
    EdgeScroll(
      children: [
        for (final filter in _Filter.values)
          Pill(
            filter == _Filter.all && unread > 0 ? '${filter.label} ($unread Baru)' : filter.label,
            tone: Tone.blue,
            large: true,
            solid: _filter == filter,
            background: _filter == filter ? null : Colors.white,
            onTap: () => setState(() => _filter = filter),
          ),
      ],
    ),
    if (shown.isEmpty)
      const EmptyState(
        title: 'Belum ada notifikasi',
        subtitle: 'Kabar soal sesi, laporan, dan pesan baru akan muncul di sini.',
      ),
    for (final group in NotificationGroup.values)
      if (shown.where((notification) => notification.group == group).toList() case final items
          when items.isNotEmpty) ...[
        SectionHeader(
          group.title,
          right: AppText(switch (items.where((notification) => notification.unread).length) {
            0 => 'Telah dibaca',
            final count => '$count notifikasi baru',
          }, variant: AppTextVariant.caption),
        ),
        for (final notification in items)
          _NotificationCard(notification, onTap: () => _open(notification)),
      ],
  ];
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard(this.notification, {required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppNotification(:tone, :unread, :tag, :action) = notification;
    final onSolid = tone == Tone.yellow ? AppColors.yellowDark : Colors.white;
    return ClayCard(
      color: unread ? Colors.white : AppColors.inputBackground,
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          CircleAvatar(
            radius: 23,
            backgroundColor: unread ? tone.solid : tone.background,
            child: Icon(
              _icons[notification.icon] ?? Mci.bell,
              size: 22,
              color: unread ? onSolid : tone.foreground,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  spacing: 6,
                  children: [
                    if (unread)
                      Semantics(
                        label: 'Belum dibaca',
                        child: const CircleAvatar(radius: 4, backgroundColor: AppColors.red),
                      ),
                    Expanded(
                      child: AppText(
                        notification.title,
                        maxLines: 2,
                        style: AppFonts.bodyBold(15, height: 20),
                      ),
                    ),
                    AppText(
                      notification.time,
                      style: AppFonts.bodyBold(
                        11,
                        color: unread && tone == Tone.red ? AppColors.red : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                AppText(
                  notification.body,
                  maxLines: 3,
                  style: AppFonts.body(14, height: 20, color: AppColors.textSecondary),
                ),
                if (tag != null || (action != null && notification.link != null))
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (tag != null) Pill(tag, tone: tone),
                        // seluruh kartu bisa diketuk, jadi ini hanya penanda
                        if (action != null && notification.link != null)
                          Pill(
                            action,
                            tone: tone,
                            // tulisan putih tidak terbaca di atas kuning
                            solid: tone != Tone.yellow,
                            background: tone == Tone.yellow ? AppColors.yellow : null,
                            large: true,
                            trailingIcon: Feather.arrowRight,
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
