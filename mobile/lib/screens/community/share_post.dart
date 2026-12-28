import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/community.dart';
import '../../utils/app_link.dart';

const _maxQuote = 140;

/// Bagikan kutipan postingan lewat menu bagikan bawaan HP.
Future<void> sharePost(CommunityPost post) {
  final text = post.text.characters;
  final quote = text.length > _maxQuote
      ? '${text.take(_maxQuote - 3).toString().trimRight()}…'
      : text;
  return SharePlus.instance.share(
    ShareParams(
      text:
          'Ada cerita hangat dari Komunitas DUBIDU yang ingin aku bagikan 🌱\n\n'
          '"$quote"\n— ${post.author}\n\n'
          'Baca selengkapnya dan ikut berbagi di aplikasi DUBIDU:\n'
          '${appLink('/postingan/${post.id}')}',
    ),
  );
}
