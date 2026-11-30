import 'package:flutter/services.dart';

final _pesoDigitavel = RegExp(r'^(?:\d{0,3}|\d{1,3}[,.]\d?)$');
final _pesoCompleto = RegExp(r'^\d{1,3}(?:[,.]\d)?$');

final TextInputFormatter formatadorPesoPet = TextInputFormatter.withFunction((
  anterior,
  novo,
) {
  if (!_pesoDigitavel.hasMatch(novo.text)) return anterior;
  return novo.copyWith(text: novo.text.replaceAll('.', ','));
});

double? interpretarPesoPet(String texto) {
  if (!_pesoCompleto.hasMatch(texto)) return null;
  final peso = double.parse(texto.replaceAll(',', '.'));
  return peso > 0 ? peso : null;
}

String formatarPesoPet(double peso) {
  final texto = peso.toString();
  return (texto.endsWith('.0') ? texto.substring(0, texto.length - 2) : texto)
      .replaceAll('.', ',');
}
