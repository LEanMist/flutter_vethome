import '../models/vet_models.dart';

/// Conversa do cliente com a veterinária. Por enquanto é só de demonstração e
/// fica em memória (não é salva nem enviada ao backend).
class ChatRepository {
  ChatRepository._();

  static const contactVeterinarianName = 'Gabriela Falcão';

  /// Conversa de exemplo com a veterinária. Fica só na sessão: não é salva.
  static final List<ChatMessage> messages = [
    const ChatMessage(
      fromClient: false,
      text: 'Olá! Como está seu pet depois da última consulta?',
    ),
    const ChatMessage(
      fromClient: true,
      text: 'Está ótimo, comendo bem e brincando.',
    ),
    const ChatMessage(
      fromClient: false,
      text: 'Que bom! Lembre-se de agendar o retorno.',
    ),
  ];

  /// Adiciona uma mensagem do cliente; texto vazio é ignorado.
  static void enviar(String text) {
    final message = text.trim();
    if (message.isNotEmpty) {
      messages.add(ChatMessage(fromClient: true, text: message));
    }
  }
}
