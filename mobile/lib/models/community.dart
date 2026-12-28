import 'tone.dart';

const postTopics = ['ADHD', 'Autism', 'Speech Delay'];

/// Batas dari server: tulisan minimal 3 karakter.
const minPostLength = 3;
const maxPostLength = 3000;
const maxPostPhotos = 5;

class CommunityPost {
  const CommunityPost({
    required this.id,
    required this.author,
    required this.role,
    required this.time,
    required this.text,
    required this.topic,
    this.avatarUrl,
    this.photos = const [],
    this.likes = 0,
    this.liked = false,
    this.comments = 0,
    this.mine = false,
  });

  CommunityPost.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      author = json['author'] as String,
      role = json['authorRole'] as String,
      avatarUrl = json['authorAvatarUrl'] as String?,
      time = _ago(json['time'] as String),
      text = json['text'] as String,
      topic = json['topic'] as String,
      photos = (json['photos'] as List).cast(),
      likes = json['likeCount'] as int,
      liked = json['likedByMe'] as bool,
      comments = json['commentCount'] as int,
      mine = json['isMine'] as bool;

  final String id;
  final String author;

  /// Peran penulis, misalnya "Orang Tua".
  final String role;
  final String? avatarUrl;

  /// "3 menit lalu"
  final String time;
  final String text;
  final String topic;
  final List<String> photos;
  final int likes;
  final bool liked;
  final int comments;
  final bool mine;

  CommunityPost copyWith({int? likes, bool? liked, int? comments}) => CommunityPost(
    id: id,
    author: author,
    role: role,
    avatarUrl: avatarUrl,
    time: time,
    text: text,
    topic: topic,
    photos: photos,
    likes: likes ?? this.likes,
    liked: liked ?? this.liked,
    comments: comments ?? this.comments,
    mine: mine,
  );
}

class PostComment {
  const PostComment({
    required this.id,
    required this.author,
    required this.role,
    required this.text,
    required this.time,
    this.avatarUrl,
    this.mine = false,
  });

  PostComment.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      author = json['author'] as String,
      role = json['authorRole'] as String,
      avatarUrl = json['authorAvatarUrl'] as String?,
      text = json['text'] as String,
      time = _ago(json['time'] as String),
      mine = json['isMine'] as bool;

  final String id;
  final String author;
  final String role;
  final String? avatarUrl;
  final String text;
  final String time;
  final bool mine;
}

/// Server mengirim "Diposting 3 menit lalu".
String _ago(String time) {
  final short = time.replaceFirst('Diposting ', '');
  return short.isEmpty ? short : short[0].toUpperCase() + short.substring(1);
}

Tone authorTone(String role) => switch (role) {
  'Psikolog' => Tone.red,
  'Shadow Teacher' => Tone.green,
  _ => Tone.blue,
};
