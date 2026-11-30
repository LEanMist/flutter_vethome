import 'package:flutter/material.dart';

import '../theme.dart';
import '../theme/vet_colors.dart';

class ChatBubble extends StatelessWidget {
  const ChatBubble({super.key, required this.text, required this.outgoing});
  final String text;
  final bool outgoing;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 44, maxWidth: 273),
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
    decoration: BoxDecoration(
      color: outgoing ? VetColors.chatSentBubble : VetColors.roseOverlay50,
      borderRadius: BorderRadius.circular(25),
    ),
    child: Text(
      text,
      textAlign: outgoing ? TextAlign.right : TextAlign.left,
      style: TextStyle(
        fontFamily: VH.headingFontFamily,
        fontSize: 12,
        height: 1.25,
        fontWeight: FontWeight.bold,
        color: outgoing ? Colors.white : VetColors.chatMessageText,
      ),
    ),
  );
}
