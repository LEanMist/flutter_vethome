import '../../models/vet_models.dart';
import '../agendamento_repository.dart';
import '../pet_repository.dart';
import '../session.dart';
import '../vacina_repository.dart';
import 'local_storage.dart';

/// Converte entre os dados em memória ([Session], [PetRepository],
/// [AgendamentoRepository], [VacinaRepository]) e o snapshot gravado em disco.
class LocalStateMapper {
  LocalStateMapper._();

  /// Snapshot do que está em memória agora.
  static LocalState capture() => LocalState(
    client: ClientData(
      name: Session.clientName,
      birthDate: Session.clientBirthDate,
      address: Session.clientAddress,
      phone: Session.clientPhone,
      email: Session.clientEmail,
      gender: Session.clientGender,
      genderCustom: Session.clientGenderCustom,
      photoBase64: Session.clientPhotoBase64,
      addresses: List.of(Session.addresses),
    ),
    pets: List.of(PetRepository.pets),
    appointments: AgendamentoRepository.snapshot(),
    vaccinations: VacinaRepository.snapshot(),
    vaccinationDemoDismissedPetIds: VacinaRepository.demoDispensadasSnapshot(),
  );

  /// Devolve a memória a um snapshot já validado (rollback de mutação inválida).
  static void restore(LocalState state) {
    Session.clientName = state.client.name;
    Session.clientBirthDate = state.client.birthDate;
    Session.clientAddress = state.client.address;
    Session.clientPhone = state.client.phone;
    Session.clientEmail = state.client.email;
    Session.clientGender = state.client.gender;
    Session.clientGenderCustom = state.client.genderCustom;
    Session.clientPhotoBase64 = state.client.photoBase64;
    Session.addresses
      ..clear()
      ..addAll(state.client.addresses);
    PetRepository.pets
      ..clear()
      ..addAll(state.pets);
    AgendamentoRepository.restore(state.appointments);
    VacinaRepository.restore(
      state.vaccinations,
      state.vaccinationDemoDismissedPetIds,
    );
  }

  /// Aplica o que foi lido do disco; `null` volta ao padrão de demonstração.
  static void applyLoaded(LocalState? state) {
    Session.clientName = state?.client.name ?? Session.defaultClientName;
    Session.clientBirthDate =
        state?.client.birthDate ?? Session.defaultClientBirthDate;
    Session.clientAddress = state?.client.address ?? '';
    Session.clientPhone = state?.client.phone ?? '';
    Session.clientEmail = state?.client.email ?? '';
    Session.clientGender = state?.client.gender ?? '';
    Session.clientGenderCustom = state?.client.genderCustom ?? '';
    Session.clientPhotoBase64 = state?.client.photoBase64;
    Session.addresses
      ..clear()
      ..addAll(state?.client.addresses ?? []);
    Session.clientPhotoPath = null;
    Session.clientPhotoBytes = null;
    PetRepository.selectedPetId = null;
    PetRepository.pets
      ..clear()
      ..addAll(state?.pets ?? PetRepository.demoPets());
    AgendamentoRepository.restore(
      state?.appointments ?? <String, List<Agendamento>>{},
    );
    VacinaRepository.restore(
      state?.vaccinations ?? <String, List<Vacina>>{},
      state?.vaccinationDemoDismissedPetIds ?? const <String>{},
    );
  }

  /// Volta tudo à demonstração padrão em memória (não mexe no CPF do login).
  static void reset() {
    Session.resetLocalClient();
    PetRepository.resetToDemo();
    AgendamentoRepository.clear();
    VacinaRepository.clear();
  }
}
