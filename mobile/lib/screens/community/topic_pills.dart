import 'package:flutter/widgets.dart';

import '../../models/community.dart';
import '../../models/tone.dart';
import '../../widgets/pill.dart';

/// Pilihan topik selebar layar.
class TopicPills extends StatelessWidget {
  const TopicPills({super.key, required this.selected, required this.onTap});

  final String? selected;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      for (final topic in postTopics)
        Expanded(
          // topik yang namanya panjang mendapat ruang lebih
          flex: topic.length + 6,
          child: Pill(
            topic,
            tone: Tone.blue,
            large: true,
            expand: true,
            solid: topic == selected,
            onTap: () => onTap(topic),
          ),
        ),
    ],
  );
}
