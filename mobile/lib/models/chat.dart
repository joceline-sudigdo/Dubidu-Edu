import 'package:cross_file/cross_file.dart';
import 'package:flutter/widgets.dart';

/// Satu baris di daftar chat.
class ChatThread {
  const ChatThread({
    required this.id,
    required this.partnerId,
    required this.name,
    required this.role,
    required this.withPsychologist,
    required this.preview,
    required this.time,
    this.avatarUrl,
    this.verified = false,
    this.child,
    this.unread = 0,
    this.done = false,
    this.muted = false,
  });

  factory ChatThread.fromJson(Map<String, dynamic> json) {
    final partner = json['partner'] as Map<String, dynamic>?;
    return ChatThread(
      id: json['id'] as String,
      partnerId: partner?['id'] as String? ?? '',
      name: partner?['name'] as String? ?? 'Pengguna Dubidu', // akunnya sudah dihapus
      role: partner?['role'] as String? ?? '',
      withPsychologist: json['type'] == 'PSYCHOLOGIST',
      avatarUrl: partner?['avatarUrl'] as String?,
      verified: partner?['verified'] as bool? ?? false,
      child: json['child'] as String?,
      preview: json['preview'] as String? ?? '',
      time: json['time'] as String,
      unread: json['unread'] as int,
      done: json['done'] as bool? ?? false,
      muted: json['muted'] as bool? ?? false,
    );
  }

  final String id;

  /// Id akun lawan bicara.
  final String partnerId;
  final String name;

  /// Peran lawan bicara, misalnya "Shadow Teacher".
  final String role;
  final bool withPsychologist;
  final String? avatarUrl;
  final bool verified;

  /// Anak yang dibicarakan. Teacher melihat inisial sampai pengajuannya diterima.
  final String? child;

  /// Isi pesan terakhir; kosong kalau belum ada pesan.
  final String preview;
  final String time;
  final int unread;
  final bool done;
  final bool muted;

  /// "Shadow Teacher • Elisya"
  String get subtitle => [role, ?child].where((part) => part.isNotEmpty).join(' • ');

  ChatThread copyWith({String? preview, int? unread, bool? muted}) => ChatThread(
    id: id,
    partnerId: partnerId,
    name: name,
    role: role,
    withPsychologist: withPsychologist,
    avatarUrl: avatarUrl,
    verified: verified,
    child: child,
    preview: preview ?? this.preview,
    time: time,
    unread: unread ?? this.unread,
    done: done,
    muted: muted ?? this.muted,
  );
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.mine,
    required this.content,
    required this.sentAt,
    this.read = false,
  });

  ChatMessage.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      mine = json['from'] == 'me',
      content = MessageContent.fromJson(json),
      sentAt = DateTime.parse(json['createdAt'] as String).toLocal(),
      read = json['read'] as bool? ?? false;

  final String id;
  final bool mine;
  final MessageContent content;
  final DateTime sentAt;

  /// Pesan saya sudah dibaca lawan bicara.
  final bool read;

  ChatMessage asRead() =>
      ChatMessage(id: id, mine: mine, content: content, sentAt: sentAt, read: true);
}

sealed class MessageContent {
  const MessageContent();

  factory MessageContent.fromJson(Map<String, dynamic> json) => switch (json['type']) {
    'image' => ImageContent(NetworkImage(json['uri'] as String? ?? '')),
    'schedule' => ScheduleContent((
      title: json['title'] as String? ?? '',
      date: json['date'] as String? ?? '',
      hours: json['hours'] as String? ?? '',
      place: json['place'] as String? ?? '',
    )),
    _ => TextContent(json['text'] as String? ?? ''),
  };

  /// Ringkasan di daftar chat, ditulis sama seperti dari server.
  String get preview;
}

class TextContent extends MessageContent {
  const TextContent(this.text);

  final String text;

  @override
  String get preview => text;
}

class ImageContent extends MessageContent {
  const ImageContent(this.image, {this.file});

  final ImageProvider image;

  /// Diisi untuk foto yang belum diunggah.
  final XFile? file;

  @override
  String get preview => '📷 Foto';
}

/// Tawaran jadwal sesi, misalnya "Selasa, 11 Agustus 2026" pukul "08:00 - 11:00 WIB".
typedef SessionOffer = ({String title, String date, String hours, String place});

class ScheduleContent extends MessageContent {
  const ScheduleContent(this.offer);

  final SessionOffer offer;

  @override
  String get preview => '📅 Jadwal sesi';

  /// Balasan otomatis saat tawaran disetujui. Kalimat ini juga menjadi tanda "Disetujui"
  /// di kartunya, baik di HP orang tua maupun teacher.
  String get approval =>
      'Setuju, Kak! ${offer.title} pada ${offer.date}, ${offer.hours} di ${offer.place}. 👍';

  /// Sudah disetujui kalau penerimanya membalas dengan [approval] setelah tawaran dikirim.
  bool isApproved(ChatMessage offer, List<ChatMessage> messages) => messages
      .skipWhile((message) => message.id != offer.id)
      .any(
        (message) =>
            message.mine != offer.mine &&
            switch (message.content) {
              TextContent(:final text) => text == approval,
              _ => false,
            },
      );
}
