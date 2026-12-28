import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

typedef LinkPart = ({String text, bool link, VoidCallback onTap});

/// Kalimat yang sebagian katanya tautan.
class LinkText extends StatefulWidget {
  const LinkText({
    super.key,
    required this.parts,
    required this.style,
    required this.linkStyle,
    this.textAlign,
  });

  final List<LinkPart> parts;
  final TextStyle style;
  final TextStyle linkStyle;
  final TextAlign? textAlign;

  @override
  State<LinkText> createState() => _LinkTextState();
}

class _LinkTextState extends State<LinkText> {
  late final _recognizers = [
    for (var i = 0; i < widget.parts.length; i++)
      TapGestureRecognizer()..onTap = () => widget.parts[i].onTap(),
  ];

  @override
  void dispose() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: widget.style,
        children: [
          for (final (i, part) in widget.parts.indexed)
            TextSpan(
              text: part.text,
              style: part.link ? widget.linkStyle : null,
              recognizer: _recognizers[i],
            ),
        ],
      ),
      textAlign: widget.textAlign,
    );
  }
}
