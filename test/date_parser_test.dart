import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/core/utils/date_parser.dart';

void main() {
  test('aceita dd/mm/aaaa, dd-mm-aaaa, dd.mm.aaaa e aaaa-mm-dd', () {
    expect(parseFlexibleDate('05/02/2007'), DateTime(2007, 2, 5));
    expect(parseFlexibleDate('05-02-2007'), DateTime(2007, 2, 5));
    expect(parseFlexibleDate('05.02.2007'), DateTime(2007, 2, 5));
    expect(parseFlexibleDate('2007-02-05'), DateTime(2007, 2, 5));
  });

  test('rejeita data inexistente, antiga demais ou futura', () {
    expect(parseFlexibleDate('31/02/2007'), isNull);
    expect(parseFlexibleDate('05/02/1800'), isNull);
    expect(parseFlexibleDate('01/01/2999'), isNull);
    expect(parseFlexibleDate('abc'), isNull);
  });
}
