import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ValueListenable;

import '../models/pet_model.dart';
import '../models/vet_models.dart';
import '../models/saved_address.dart';
import '../core/utils/pet_images.dart';
import '../core/utils/pet_photo.dart';
import '../core/utils/form_fields.dart';
import '../core/utils/formatters.dart';
import '../core/utils/date_parser.dart';
import 'agendamento_repository.dart';
import 'chat_repository.dart';
import 'local/local_persistence.dart';
import 'local/local_storage.dart';
import 'local/persistence_exceptions.dart';
import 'pet_repository.dart';
import 'session.dart';
import 'vacina_repository.dart';

// As telas importam as exceções daqui; mantém o caminho antigo funcionando.
export 'local/persistence_exceptions.dart';

/// Interface de dados das telas, com snapshot local após cada mutação suportada.
class VetRepository {
  VetRepository._();

  // Persistência local: a mecânica está em [LocalPersistence]. Estes acessos
  // existem para as telas e testes que ainda usam VetRepository.
  static LocalLoadStatus get persistenceStatus =>
      LocalPersistence.persistenceStatus;
  static ValueListenable<bool> get unsavedChanges =>
      LocalPersistence.unsavedChanges;
  static ValueListenable<bool> get savingChanges =>
      LocalPersistence.savingChanges;
  static bool get persistenceBlocked => LocalPersistence.persistenceBlocked;

  static Object? get lastPersistenceError =>
      LocalPersistence.lastPersistenceError;
  static set lastPersistenceError(Object? value) =>
      LocalPersistence.lastPersistenceError = value;

  /// Deve terminar antes de runApp. Também permite simular reinício nos testes.
  static Future<void> initialize({LocalStorage? storage}) =>
      LocalPersistence.initialize(storage: storage);

  /// Substitui o estado desta sessão pela revisão salva por outra janela.
  static Future<bool> reloadLatestAfterConflict() =>
      LocalPersistence.reloadLatestAfterConflict();

  static Future<void> retryInitialization() =>
      LocalPersistence.retryInitialization();

  /// Aguarda a fila; false indica falha, sem lançar erro assíncrono nas telas.
  static Future<bool> flush() => LocalPersistence.flush();

  /// Remove o snapshot local e retorna à demonstração padrão em memória.
  static Future<bool> clearLocalData() => LocalPersistence.clearLocalData();

  /// Tenta gravar o último estado válido sem reaplicar a ação que o gerou.
  static Future<bool> retrySave() => LocalPersistence.retrySave();

  static void _ensurePersistenceWritable() => LocalPersistence.ensureWritable();

  static void _save() => LocalPersistence.save();

  // Dados do cliente: a fonte única é [Session]. Estes acessos existem para
  // as telas e testes que ainda usam VetRepository.
  static String get clientName => Session.clientName;
  static set clientName(String value) => Session.clientName = value;

  static DateTime get clientBirthDate => Session.clientBirthDate;
  static set clientBirthDate(DateTime value) =>
      Session.clientBirthDate = value;

  static String get clientEmail => Session.clientEmail;
  static set clientEmail(String value) => Session.clientEmail = value;

  static String get clientAddress => Session.clientAddress;
  static set clientAddress(String value) => Session.clientAddress = value;

  static String get clientPhone => Session.clientPhone;
  static set clientPhone(String value) => Session.clientPhone = value;

  static String get clientGender => Session.clientGender;
  static set clientGender(String value) => Session.clientGender = value;

  static String get clientGenderCustom => Session.clientGenderCustom;
  static set clientGenderCustom(String value) =>
      Session.clientGenderCustom = value;

  static String? get clientPhotoBase64 => Session.clientPhotoBase64;
  static set clientPhotoBase64(String? value) =>
      Session.clientPhotoBase64 = value;

  static String? get clientPhotoPath => Session.clientPhotoPath;
  static set clientPhotoPath(String? value) => Session.clientPhotoPath = value;

  // No Web, o caminho do picker é temporário; conserva a foto nesta sessão.
  static Uint8List? get clientPhotoBytes => Session.clientPhotoBytes;
  static set clientPhotoBytes(Uint8List? value) =>
      Session.clientPhotoBytes = value;
  static Uint8List? get clientPhotoBytes => Session.clientPhotoBytes;
  static set clientPhotoBytes(Uint8List? value) =>
      Session.clientPhotoBytes = value;

  static List<SavedAddress> get addresses => Session.addresses;

  // Pets: a fonte única é [PetRepository].
  static List<PetModel> get pets => PetRepository.pets;

  static String? get selectedPetId => PetRepository.selectedPetId;
  static set selectedPetId(String? value) =>
      PetRepository.selectedPetId = value;

  static PetModel? petById(String id) => PetRepository.petById(id);

  static PetModel? get selectedPet => PetRepository.selectedPet;
  static String? get selectedPetId => PetRepository.selectedPetId;
  static set selectedPetId(String? value) =>
      PetRepository.selectedPetId = value;

  static PetModel? petById(String id) => PetRepository.petById(id);

  static PetModel? get selectedPet => PetRepository.selectedPet;

  // Compatibilidade com as telas antigas; a seleção é armazenada por ID.
  static int get selectedPetIndex => PetRepository.selectedPetIndex;
  static set selectedPetIndex(int index) =>
      PetRepository.selectedPetIndex = index;


  // O nome precisa continuar const: chat_page o usa em uma constante.
  static const contactVeterinarianName = ChatRepository.contactVeterinarianName;

  static List<ChatMessage> get chatMessages => ChatRepository.messages;

  static void sendChatMessage(String text) => ChatRepository.enviar(text);

  static PetProfile perfil(String petId) => PetRepository.perfil(petId);

  static bool authenticate(String email, String password) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.trim()) &&
      password.trim().isNotEmpty &&
      password.length >= 6 &&
      !hasDifferentLocalClientEmail(email);

  /// Esta demonstração mantém um único perfil local por instalação.
  static bool hasDifferentLocalClientEmail(String? email) =>
      Session.hasDifferentLocalClientEmail(email);

  /// Detecta uma tentativa de trocar o perfil sem fornecer o e-mail salvo.
  static bool hasLocalClientIdentityConflict({String? email, String? name}) =>
      Session.hasLocalClientIdentityConflict(email: email, name: name);

  static void registerClient(Map<String, String> values) {
    _ensurePersistenceWritable();
    if (!values.keys.any((key) => key.startsWith('client.'))) return;
    if (hasLocalClientIdentityConflict(
      email: values['client.E-mail'],
      name: values['client.Nome Completo'],
    )) {
      throw const LocalProfileConflictException();
    }
    clientName = values['client.Nome Completo']?.trim().isNotEmpty == true
        ? values['client.Nome Completo']!.trim()
        : clientName;
    clientEmail = values['client.E-mail']?.trim() ?? clientEmail;
    clientPhone =
        values['client.Telefone/Celular']?.replaceAll(RegExp(r'\D'), '') ??
        clientPhone;
    clientGender = values['client.Gênero/Sexo']?.trim() ?? clientGender;
    if (values.containsKey('client.Gênero personalizado')) {
      clientGenderCustom = clientGender == 'Outro'
          ? values['client.Gênero personalizado']!.trim()
          : '';
    }
    if (values['client.Endereço']?.trim().isNotEmpty == true) {
      final address = SavedAddress(
        id:
            addresses.firstOrNull?.id ??
            'address-${DateTime.now().microsecondsSinceEpoch}',
        street: values['client.Endereço']!.trim(),
        name: values.containsKey('client.Nome do Endereço')
            ? values['client.Nome do Endereço']!.trim()
            : addresses.firstOrNull?.name ?? '',
        number: values['client.Número']?.trim() ?? '',
        complement: values['client.Complemento']?.trim() ?? '',
        city: values['client.Cidade']?.trim() ?? '',
        cep: values['client.CEP']?.trim() ?? '',
      );
      if (addresses.isEmpty) {
        addresses.add(address);
      } else {
        addresses[0] = address;
      }
      clientAddress = address.summary;
    }
    final birth = values['client.Data de Nascimento'];
    if (birth != null) {
      clientBirthDate = parseFlexibleDate(birth) ?? clientBirthDate;
    }
    _save();
  }

  /// Atualiza o perfil local selecionado; a edição do e-mail faz parte dessa
  /// edição, enquanto [registerClient] protege o fluxo de um novo cadastro.
  static void updateClient({
    String? name,
    DateTime? birthDate,
    String? address,
    String? phone,
    String? email,
  }) {
    _ensurePersistenceWritable();
    if (name != null) clientName = name;
    if (birthDate != null) clientBirthDate = birthDate;
    if (address != null) {
      clientAddress = address;
      if (address.isNotEmpty) {
        final item = SavedAddress(
          id: addresses.firstOrNull?.id ?? 'address-legacy',
          street: address,
          name: addresses.firstOrNull?.name ?? '',
        );
        if (addresses.isEmpty) {
          addresses.add(item);
        } else {
          addresses[0] = item;
        }
      } else {
        addresses.clear();
      }
    }
    if (phone != null) clientPhone = phone;
    if (email != null) clientEmail = email;
    _save();
  }

  static void saveAddress(SavedAddress address) {
    _ensurePersistenceWritable();
    final index = addresses.indexWhere((a) => a.id == address.id);
    if (index < 0) {
      addresses.add(address);
    } else {
      addresses[index] = address;
    }
    clientAddress = addresses.firstOrNull?.summary ?? '';
    _save();
  }

  static void removeAddress(String id) {
    _ensurePersistenceWritable();
    addresses.removeWhere((a) => a.id == id);
    clientAddress = addresses.firstOrNull?.summary ?? '';
    _save();
  }

  static List<Agendamento> realAppointments(String petId) =>
      AgendamentoRepository.reais(petId);

  static void _checkPhoto(
    String? photo, {
    String? exceptId,
    bool replacingClientPhoto = false,
  }) {
    if (photo == null) return;
    final petPhotosSize = pets
        .where((p) => p.id != exceptId)
        .fold<int>(0, (total, p) => total + (p.photoBase64?.length ?? 0));
    final clientPhotoSize = replacingClientPhoto
        ? 0
        : clientPhotoBase64?.length ?? 0;
    if (!PetPhoto.isValid(photo) ||
        petPhotosSize + clientPhotoSize + photo.length >
            PetPhoto.maxTotalEncodedLength) {
      throw const FormatException(
        'Limite local de fotos atingido. Escolha uma imagem menor.',
      );
    }
  }

  static Future<bool> updateClientPhoto(String photoBase64) async {
    _ensurePersistenceWritable();
    _checkPhoto(photoBase64, replacingClientPhoto: true);
    clientPhotoBase64 = photoBase64;
    _save();
    return flush();
  }

  static Future<bool> updatePetPhoto(String id, String photo) async {
    _ensurePersistenceWritable();
    final pet = petById(id);
    if (pet == null) return false;
    _checkPhoto(photo, exceptId: id);
    updatePet(pet, pet.copyWith(photoBase64: photo));
    return flush();
  }

  static PetModel addPet({
    String? photoBase64,
    bool? neutered,
    required String name,
    required String species,
    required String sex,
    required double weightKg,
    required DateTime birthDate,
    required String breed,
  }) {
    _ensurePersistenceWritable();
    if (petNameExists(name)) {
      throw ArgumentError.value(
        name,
        'name',
        'Já existe um pet com esse nome.',
      );
    }
    if (!isValidPetWeight(weightKg)) {
      throw const FormatException('Informe um peso válido em kg (até 250).');
    }
    _checkPhoto(photoBase64);
    final age = ageInYears(birthDate, DateTime.now());
    final pet = PetModel(
      photoBase64: photoBase64,
      name: name.trim(),
      imagePath: PetImages.forSpecies(species) ?? '',
      description: '$species • $age anos • $sex',
      species: species,
      sex: sex,
      weightKg: weightKg,
      birthDate: birthDate,
      breed: breed,
      neutered: neutered,
    );
    pets.add(pet);
    _save();
    return pet;
  }

  static bool petNameExists(String name, {String? except}) => pets.any(
    (pet) =>
        pet.name.toLowerCase() == name.trim().toLowerCase() &&
        pet.name.toLowerCase() != except?.toLowerCase(),
  );

  static void updatePet(PetModel previous, PetModel updated) {
    _ensurePersistenceWritable();
    final index = pets.indexWhere((pet) => pet.id == previous.id);
    if (index < 0) return;
    if (updated.id != previous.id) {
      throw ArgumentError('A edição deve preservar o ID do pet.');
    }
    if (updated.weightKg != pets[index].weightKg &&
        updated.weightKg != null &&
        !isValidPetWeight(updated.weightKg)) {
      throw const FormatException('Informe um peso válido em kg (até 250).');
    }
    _checkPhoto(updated.photoBase64, exceptId: updated.id);
    pets[index] = updated;
    _save();
  }

  static void removePet(PetModel pet) {
    _ensurePersistenceWritable();
    final previousSelectedPetId = selectedPetId;
    final selectedId = selectedPet?.id;
    pets.removeWhere((item) => item.id == pet.id);
    AgendamentoRepository.removeDoPet(pet.id);
    VacinaRepository.removeDoPet(pet.id);
    selectedPetId = selectedId == pet.id ? pets.firstOrNull?.id : selectedId;
    try {
      _save();
    } catch (_) {
      selectedPetId = previousSelectedPetId;
      rethrow;
    }
  }

  static void addAgendamento(String petId, Agendamento agendamento) {
    _ensurePersistenceWritable();
    AgendamentoRepository.adicionar(petId, agendamento);
    _save();
  }

  /// Confere conflitos somente contra consultas criadas pelo usuário.
  /// Eventos de demonstração não ocupam horários reais.
  static bool hasAppointmentConflict({
    required String petId,
    required String veterinarian,
    required DateTime start,
    required DateTime end,
  }) => AgendamentoRepository.temConflito(
    petId: petId,
    veterinarian: veterinarian,
    start: start,
    end: end,
  );

  /// Remove somente a mesma consulta salva; eventos de demonstração ficam fora
  /// da lista do repositório.
  static bool removeAgendamento(String petId, Agendamento agendamento) {
    _ensurePersistenceWritable();
    if (!AgendamentoRepository.remover(petId, agendamento)) return false;
    _save();
    return true;
  }

  static List<Consulta> consultas(String petId) =>
      AgendamentoRepository.consultas(petId);

  static List<Agendamento> agendamentos(String petId) =>
      AgendamentoRepository.listar(petId);

  static List<Vacina> realVaccines(String petId) =>
      VacinaRepository.reais(petId);

  static void saveVaccine(String petId, Vacina vaccine) {
    _ensurePersistenceWritable();
    VacinaRepository.salvar(petId, vaccine);
    _save();
  }

  static void removeVaccine(String petId, String vaccineId) {
    _ensurePersistenceWritable();
    VacinaRepository.remover(petId, vaccineId);
    _save();
  }

  static bool usesDemoVaccines(String petId) =>
      VacinaRepository.usaDemonstracao(petId);

  static List<Vacina> _demoVaccines(PetSpecies? species) =>
      [
            Vacina(
              nome: 'V10',
              aplicada: _hoje.subtract(const Duration(days: 200)),
              proxima: _hoje.add(const Duration(days: 165)),
            ),
            Vacina(
              nome: 'Antirrábica',
              aplicada: _hoje.subtract(const Duration(days: 120)),
              proxima: _hoje.add(const Duration(days: 245)),
            ),
            Vacina(
              nome: 'Giardia',
              aplicada: _hoje.subtract(const Duration(days: 150)),
              proxima: _hoje.add(const Duration(days: 20)),
            ),
            Vacina(
              nome: 'V4',
              aplicada: _hoje.subtract(const Duration(days: 150)),
              proxima: _hoje.add(const Duration(days: 20)),
            ),
          ]
          .where(
            (sample) =>
                ServiceCatalog.vaccinesFor(species).contains(sample.nome),
          )
          .toList();

  static List<Agendamento> agendamentos(String petId) => petById(petId) == null
      ? []
      : [
          Agendamento(
            data: _hoje.add(const Duration(days: 5, hours: 14, minutes: 30)),
            tipo: 'Consulta Geral',
            veterinario: 'Dra. Ana Silva',
            local: 'Clínica VetHome',
            status: StatusAgendamento.confirmado,
          ),
          Agendamento(
            data: _hoje.add(const Duration(days: 20, hours: 10)),
            tipo: 'Vacinação',
            veterinario: 'Dr. João Mendes',
            local: 'Unidade Central',
            status: StatusAgendamento.pendente,
          ),
          ...?_novosAgendamentos[petId],
        ];
}

class PersistenceBlockedException implements Exception {
  const PersistenceBlockedException();

  @override
  String toString() =>
      'O armazenamento local está protegido contra alterações nesta sessão.';
}