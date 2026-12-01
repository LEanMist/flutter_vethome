import 'package:flutter/material.dart';

import '../theme.dart';
import '../theme/vet_colors.dart';

class ChatComposer extends StatelessWidget {
  const ChatComposer({
    super.key,
    required this.controller,
    required this.onSend,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
    this.gap = 16,
  });

  final TextEditingController controller;
  final VoidCallback onSend;
  final EdgeInsets padding;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(100);
    return ColoredBox(
      color: VetColors.chatComposerBackground,
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(
                    color: VetColors.brown.withValues(alpha: .16),
                  ),
                  boxShadow: VH.controlShadow,
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    transform: GradientRotation(-.177),
                    colors: [VetColors.pinkOverlay50, VetColors.roseOverlay50],
                    stops: [.25, 1],
                  ),
                ),
                child: TextField(
                  controller: controller,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => onSend(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: VetColors.brownOnRose,
                    fontFamily: VH.headingFontFamily,
                    fontSize: 15,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Mensagem',
                    hintStyle: const TextStyle(color: VetColors.brownOnRose),
                    filled: false,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: OutlineInputBorder(
                      borderRadius: radius,
                      borderSide: const BorderSide(
                        color: VetColors.brown,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: gap),
            DecoratedBox(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: VetColors.brown,
                boxShadow: VH.controlShadow,
              ),
              child: SizedBox.square(
                dimension: 50,
                child: IconButton(
                  tooltip: 'Enviar mensagem',
                  onPressed: onSend,
                  style:
                      IconButton.styleFrom(
                        foregroundColor: Colors.white,
                        shape: const CircleBorder(),
                      ).copyWith(
                        side: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.focused)
                              ? const BorderSide(color: Colors.white, width: 2)
                              : BorderSide.none,
                        ),
                      ),
                  icon: const Icon(Icons.send_outlined, size: 28),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
