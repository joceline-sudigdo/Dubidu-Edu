import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_text.dart';
import 'back_button.dart';
import 'tappable.dart';

/// Kerangka ruang chat: kepala, pesan yang selalu mulai dari yang terbaru, dan kolom tulis.
class ChatLayout extends StatelessWidget {
  const ChatLayout({
    super.key,
    required this.header,
    required this.messages,
    required this.composer,
    this.controller,
    this.spacing = 12,
  });

  final Widget header;
  final List<Widget> messages;
  final Widget composer;

  /// Posisi 0 = pesan terbaru.
  final ScrollController? controller;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    Widget centered(Widget child) => Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxContentWidth),
        child: child,
      ),
    );
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            centered(header),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  controller: controller,
                  reverse: true,
                  // percakapan pendek tetap mulai dari atas
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: centered(
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: spacing,
                            children: messages,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: centered(composer),
            ),
          ],
        ),
      ),
    );
  }
}

class ChatHeader extends StatelessWidget {
  const ChatHeader({
    super.key,
    required this.name,
    required this.status,
    this.avatar,
    this.badge,
    this.action,
  });

  final String name;
  final Widget status;
  final Widget? avatar;

  /// Ikon di samping nama.
  final Widget? badge;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        spacing: 10,
        children: [
          const AppBackButton(),
          ?avatar,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  spacing: 4,
                  children: [
                    Flexible(
                      child: Semantics(
                        header: true,
                        child: AppText(name, maxLines: 1, style: AppFonts.headingSemiBold(17)),
                      ),
                    ),
                    ?badge,
                  ],
                ),
                status,
              ],
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}

/// Posisi pesan: kanan untuk [mine], kiri untuk lawan bicara, paling lebar 86% layar.
class MessageAlign extends StatelessWidget {
  const MessageAlign({super.key, required this.mine, required this.child, this.fill = false});

  final bool mine;
  final Widget child;

  /// Pakai lebar penuh 86%, untuk kartu.
  final bool fill;

  @override
  Widget build(BuildContext context) {
    final alignment = mine ? Alignment.centerRight : Alignment.centerLeft;
    return Align(
      alignment: alignment,
      child: FractionallySizedBox(
        widthFactor: 0.86,
        child: fill ? child : Align(alignment: alignment, child: child),
      ),
    );
  }
}

class ChatBubble extends StatelessWidget {
  const ChatBubble({
    super.key,
    required this.mine,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  });

  ChatBubble.text(String text, {super.key, required this.mine})
    : padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child = AppText(
        text,
        style: AppFonts.body(15, height: 22, color: mine ? Colors.white : null),
      );

  final bool mine;
  final Widget child;
  final EdgeInsets padding;

  static BorderRadius radius({required bool mine}) => BorderRadius.circular(22).copyWith(
    bottomRight: Radius.circular(mine ? 6 : 22),
    bottomLeft: Radius.circular(mine ? 22 : 6),
  );

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: mine ? AppColors.primary : Colors.white,
      borderRadius: radius(mine: mine),
      border: Border.all(color: mine ? AppColors.primary : AppColors.border),
    ),
    child: child,
  );
}

/// Kolom tulis pesan yang membesar mengikuti isinya.
class ChatInput extends StatelessWidget {
  const ChatInput({
    super.key,
    required this.controller,
    required this.hint,
    this.leading,
    this.trailing,
    this.onTap,
  });

  final TextEditingController controller;
  final String hint;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 50),
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      color: AppColors.inputBackground,
      borderRadius: BorderRadius.circular(25),
    ),
    child: Row(
      spacing: 10,
      children: [
        ?leading,
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: TextField(
              controller: controller,
              onTap: onTap,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              style: AppFonts.body(15),
              decoration: InputDecoration.collapsed(
                hintText: hint,
                hintStyle: AppFonts.body(15, color: AppColors.placeholder),
              ),
            ),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// Tombol bulat di samping kolom tulis.
class ChatActionButton extends StatelessWidget {
  const ChatActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.size = 50,
  });

  final IconData icon;
  final String label;

  /// `null` = tombol nonaktif.
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) => Tappable(
    label: label,
    onTap: onTap,
    borderRadius: BorderRadius.circular(size / 2),
    child: CircleAvatar(
      radius: size / 2,
      backgroundColor: onTap == null ? AppColors.disabled : AppColors.primary,
      child: Icon(icon, size: 20, color: Colors.white),
    ),
  );
}
