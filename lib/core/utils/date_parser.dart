DateTime? parseFlexibleDate(String value) {
  final text = value.trim();
  if (text.isEmpty) return null;

  final parts = text.split(RegExp(r'[/.\-]'));
  if (parts.length != 3) return null;

  final first = int.tryParse(parts[0]);
  final second = int.tryParse(parts[1]);
  final third = int.tryParse(parts[2]);
  if (first == null || second == null || third == null) return null;

  final yearFirst = parts[0].length == 4;
  final day = yearFirst ? third : first;
  final month = second;
  final year = yearFirst ? first : third;

  if (year < 1900) return null;

  final date = DateTime(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    return null;
  }

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  if (date.isAfter(today)) return null;

  return date;
}
