import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/data/chat_repository.dart';
import 'package:flutter_vethome/data/vet_repository.dart';
import 'package:flutter_vethome/models/vet_models.dart';

void main() {
  late List<ChatMessage> original;

  setUp(() => original = List.of(ChatRepository.messages));

  tearDown(() {
    ChatRepository.messages
      ..clear()
      ..addAll(original);
  });

  test('começa com a conversa de exemplo, iniciada pela veterinária', () {
    expect(ChatRepository.messages, isNotEmpty);
    expect(ChatRepository.messages.first.fromClient, isFalse);
  });

  test('enviar adiciona a mensagem do cliente sem espaços nas pontas', () {
    final antes = ChatRepository.messages.length;

    ChatRepository.enviar('  Olá, doutora!  ');

    expect(ChatRepository.messages, hasLength(antes + 1));
    expect(ChatRepository.messages.last.text, 'Olá, doutora!');
    expect(ChatRepository.messages.last.fromClient, isTrue);
  });

  test('enviar ignora texto vazio', () {
    final antes = ChatRepository.messages.length;

    ChatRepository.enviar('   ');
    ChatRepository.enviar('');

    expect(ChatRepository.messages, hasLength(antes));
  });

  test('VetRepository repassa para o ChatRepository', () {
    expect(
      identical(VetRepository.chatMessages, ChatRepository.messages),
      isTrue,
    );
    expect(
      VetRepository.contactVeterinarianName,
      ChatRepository.contactVeterinarianName,
    );

    VetRepository.sendChatMessage('Pelo VetRepository');
    expect(ChatRepository.messages.last.text, 'Pelo VetRepository');
  });
}
