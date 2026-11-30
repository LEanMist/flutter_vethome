import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

final tz.Location _saoPaulo = (() {
  tz_data.initializeTimeZones();
  return tz.getLocation('America/Sao_Paulo');
})();

DateTime agoraSaoPaulo() => tz.TZDateTime.now(_saoPaulo);

DateTime hojeSaoPaulo() {
  final agora = agoraSaoPaulo();
  return DateTime(agora.year, agora.month, agora.day);
}

DateTime inicioProximoDiaSaoPaulo(DateTime instante) {
  final local = tz.TZDateTime.from(instante, _saoPaulo);
  return tz.TZDateTime(_saoPaulo, local.year, local.month, local.day + 1);
}

DateTime dataHoraSaoPaulo(DateTime data, int hora, int minuto) =>
    tz.TZDateTime(_saoPaulo, data.year, data.month, data.day, hora, minuto);
