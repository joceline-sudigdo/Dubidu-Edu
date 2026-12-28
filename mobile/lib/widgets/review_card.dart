import 'package:material_ui/material_ui.dart';

import '../models/teacher.dart';
import '../theme/app_theme.dart';
import 'app_text.dart';
import 'avatar.dart';
import 'clay_card.dart';
import 'stars.dart';

/// Ulasan orang tua untuk shadow teacher.
class ReviewCard extends StatelessWidget {
  const ReviewCard(this.review, {super.key, this.footer});

  final TeacherReview review;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final text = review.text ?? '';
    return ClayCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            spacing: 12,
            children: [
              Avatar(name: review.name, url: review.avatarUrl, size: 40),
              Expanded(child: AppText(review.name, maxLines: 1, style: AppFonts.bodyBold(15))),
              Stars(review.rating),
            ],
          ),
          if (text.isNotEmpty)
            AppText(
              '“$text”',
              style: AppFonts.body(15, height: 22).copyWith(fontStyle: FontStyle.italic),
            ),
          ?footer,
        ],
      ),
    );
  }
}
