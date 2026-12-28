import 'tone.dart';

enum NotificationGroup {
  today('Hari Ini'),
  yesterday('Kemarin'),
  week('Minggu Ini'),
  older('Sebelumnya');

  const NotificationGroup(this.title);

  final String title;
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.group,
    required this.category,
    required this.icon,
    required this.tone,
    required this.title,
    required this.body,
    required this.time,
    required this.unread,
    this.tag,
    this.action,
    this.link,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) => AppNotification(
    id: json['id'] as String,
    group: NotificationGroup.values.asNameMap()[json['group']] ?? NotificationGroup.older,
    category: json['category'] as String,
    icon: json['icon'] as String? ?? 'bell',
    tone: json['tone'] == null ? Tone.blue : Tone.fromJson(json['tone']),
    title: json['title'] as String,
    body: json['body'] as String,
    time: json['time'] as String,
    unread: json['unread'] as bool,
    tag: json['tag'] as String?,
    action: json['action'] as String?,
    link: json['link'] as String?,
  );

  final String id;
  final NotificationGroup group;

  /// `chat`, `booking`, `laporan`, atau `lainnya`.
  final String category;

  /// Nama ikon Material Community, misalnya `message-text`.
  final String icon;
  final Tone tone;
  final String title;
  final String body;

  /// "28 mnt lalu", "Kemarin, 16:20"
  final String time;
  final bool unread;
  final String? tag;

  /// Tulisan tombolnya, misalnya "Buka Laporan".
  final String? action;

  /// Halaman yang dibuka saat diketuk.
  final String? link;

  AppNotification asRead() => AppNotification(
    id: id,
    group: group,
    category: category,
    icon: icon,
    tone: tone,
    title: title,
    body: body,
    time: time,
    unread: false,
    tag: tag,
    action: action,
    link: link,
  );
}
