import 'package:material_ui/material_ui.dart';

import '../models/engagement.dart';
import '../theme/app_theme.dart';

/// Batang kemajuan sesi; angkanya selalu tertulis di dekatnya.
class EngagementProgress extends StatelessWidget {
  const EngagementProgress(this.engagement, {super.key});

  final Engagement engagement;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LinearProgressIndicator(
      value: engagement.progress,
      minHeight: 12,
      color: AppColors.primary,
      backgroundColor: AppColors.inputBackground,
      borderRadius: BorderRadius.circular(6),
    ),
  );
}
