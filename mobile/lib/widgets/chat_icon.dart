import 'package:flutter/widgets.dart';

/// Ikon chat yang sama dengan tab bawah.
class ChatIcon extends StatelessWidget {
  const ChatIcon({super.key, this.size = 20, this.color = const Color(0xFFFFFFFF)});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      Image.asset('assets/images/icons/chat.png', width: size, height: size, color: color);
}
