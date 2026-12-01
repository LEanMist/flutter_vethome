import 'package:flutter/material.dart';

import '../data/vet_repository.dart';
import '../theme.dart';
import '../theme/vet_colors.dart';
import '../widgets.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/chat_composer.dart';

const String _chatVeterinarianName = VetRepository.contactVeterinarianName;

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ctrl = TextEditingController();
  final _messagesScrollController = ScrollController();

  @override
  void dispose() {
    ctrl.dispose();
    _messagesScrollController.dispose();
    super.dispose();
  }

  void enviar() {
    final text = ctrl.text.trim();
    if (text.isEmpty) return;
    setState(() => VetRepository.sendChatMessage(text));
    ctrl.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollUntilAtEnd();
    });
  }

  Future<void> _scrollUntilAtEnd() async {
    for (var attempt = 0; attempt < 5; attempt++) {
      if (!mounted || !_messagesScrollController.hasClients) return;
      final position = _messagesScrollController.position;
      await _messagesScrollController.animateTo(
        position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
      if (!mounted || !_messagesScrollController.hasClients) return;
      final updatedPosition = _messagesScrollController.position;
      if (updatedPosition.pixels >= updatedPosition.maxScrollExtent - 1) {
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return VHPage(
      tab: '/chat',
      showPetsTab: true,
      children: [
        const VHHeader('Chat', showBack: false),
        Padding(
          padding: MediaQuery.sizeOf(context).width < VH.desktopBreakpoint
              ? const EdgeInsets.fromLTRB(12, 22, 12, 16)
              : const EdgeInsets.all(16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < VH.desktopBreakpoint) {
                return _conversation(context);
              }
              return Row(
                key: const ValueKey('chat-desktop-layout'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 300, child: _vetCard(context)),
                  const SizedBox(width: 28),
                  Expanded(child: _conversation(context)),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _vetCard(BuildContext context) => Material(
    color: VH.card,
    borderRadius: BorderRadius.circular(VH.radiusCard),
    child: InkWell(
      borderRadius: BorderRadius.circular(VH.radiusCard),
      onTap: () => Navigator.pushNamed(context, '/sobre'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Image.asset(
              'assets/imagens/figma/vethomepng-2.png',
              width: 120,
              height: 120,
            ),
            const Text(
              _chatVeterinarianName,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: VH.headingFontFamily,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text('Ver informações', textAlign: TextAlign.center),
          ],
        ),
      ),
    ),
  );

  Widget _conversation(BuildContext context) {
    final viewport = MediaQuery.sizeOf(context);
    final mobile = viewport.width < VH.desktopBreakpoint;
    final bubbleWidth = (viewport.width - 48).clamp(0.0, 273.0).toDouble();
    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;
    final view = View.of(context);
    final statusHeight = view.viewPadding.top / view.devicePixelRatio;
    final cardHeight =
        (viewport.height - keyboardHeight - statusHeight - (mobile ? 288 : 230))
            .clamp(keyboardHeight > 0 ? 180 : 420, 680)
            .toDouble();

    return Container(
      key: const ValueKey('chat-conversation-card'),
      height: cardHeight,
      decoration: insetBox(color: VH.muted, radius: 25),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: ListView(
                controller: _messagesScrollController,
                padding: const EdgeInsets.only(top: 25),
                children: [
                  for (final (index, message)
                      in VetRepository.chatMessages.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Align(
                        alignment: message.fromClient
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: SizedBox(
                          width: bubbleWidth,
                          child: Column(
                            crossAxisAlignment: message.fromClient
                                ? CrossAxisAlignment.end
                                : CrossAxisAlignment.start,
                            children: [
                              Semantics(
                                container: true,
                                explicitChildNodes: true,
                                button: !message.fromClient,
                                label: message.fromClient
                                    ? VetRepository.clientName
                                    : 'Ver informações sobre $_chatVeterinarianName',
                                onTap: message.fromClient
                                    ? null
                                    : () => Navigator.pushNamed(
                                        context,
                                        '/sobre',
                                      ),
                                child: ExcludeSemantics(
                                  child: Material(
                                    type: MaterialType.transparency,
                                    child: InkWell(
                                      onTap: message.fromClient
                                          ? null
                                          : () => Navigator.pushNamed(
                                              context,
                                              '/sobre',
                                            ),
                                      child: SizedBox(
                                        width: bubbleWidth,
                                        child: Text(
                                          message.fromClient
                                              ? VetRepository.clientName
                                              : _chatVeterinarianName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: message.fromClient
                                              ? TextAlign.right
                                              : TextAlign.left,
                                          style: const TextStyle(
                                            fontFamily: VH.headingFontFamily,
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                            color: VetColors.brownSecondary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              ChatBubble(
                                text: message.text,
                                outgoing: message.fromClient,
                              ),
                              const SizedBox(height: 2),
                              Icon(
                                Icons.done_all_rounded,
                                key: ValueKey('chat-message-check-$index'),
                                size: 12,
                                color: VetColors.brownSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          _composer(context),
        ],
      ),
    );
  }

  double _composerHeight(BuildContext context) {
    final extraText = (MediaQuery.textScalerOf(context).scale(16) - 16).clamp(
      0.0,
      double.infinity,
    );
    return 80 + extraText * 1.5;
  }

  Widget _composer(BuildContext context) => SizedBox(
    key: const ValueKey('chat-composer'),
    height: _composerHeight(context),
    child: ChatComposer(controller: ctrl, onSend: enviar),
  );
}
