class GabrielaAppointment {
  const GabrielaAppointment({
    required this.startTime,
    required this.endTime,
    required this.clientName,
    required this.clientFullName,
    required this.petName,
    required this.service,
    this.services = const [],
    this.unnamedServiceCount = 0,
    required this.address,
    this.serviceDescription = '',
    this.imageAsset,
    this.sex,
    this.species,
    this.weight,
    this.birthDate,
    this.breed,
    this.isDemonstration = false,
  });

  final String startTime, endTime, clientName, clientFullName, petName;
  final String service, serviceDescription, address;
  final List<String> services;
  final int unnamedServiceCount;

  List<String> get requestedServices => services.isEmpty ? [service] : services;

  final String? imageAsset, species, sex, weight, breed;
  final DateTime? birthDate;
  final bool isDemonstration;
}
