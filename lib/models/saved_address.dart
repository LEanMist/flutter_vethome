import 'json_fields.dart';

class SavedAddress {
  const SavedAddress({
    required this.id,
    required this.street,
    this.name = '',
    this.number = '',
    this.complement = '',
    this.city = '',
    this.district = '',
    this.state = '',
    this.cep = '',
  });
  final String id, street, name, number, complement, city, district, state, cep;
  List<String> get lines => [
    [street, number].where((v) => v.trim().isNotEmpty).join(', '),
    district,
    [city, state].where((v) => v.trim().isNotEmpty).join(' — '),
    if (complement.trim().isNotEmpty) 'Complemento: $complement',
  ].where((v) => v.trim().isNotEmpty).toList();

  String get summary => [
    street,
    number,
    complement,
    district,
    city,
    state,
    cep,
  ].where((v) => v.trim().isNotEmpty).join(', ');
  Map<String, dynamic> toJson() => {
    'id': id,
    'street': street,
    'name': name,
    'number': number,
    'complement': complement,
    'city': city,
    'district': district,
    'state': state,
    'cep': cep,
  };
  factory SavedAddress.fromJson(Map<String, dynamic> json) => SavedAddress(
    id: jsonString(json, 'id'),
    street: jsonString(json, 'street'),
    name: jsonString(json, 'name'),
    number: jsonString(json, 'number'),
    complement: jsonString(json, 'complement'),
    city: jsonString(json, 'city'),
    district: jsonOptionalString(json, 'district') ?? '',
    state: jsonOptionalString(json, 'state') ?? '',
    cep: jsonString(json, 'cep'),
  );
}
