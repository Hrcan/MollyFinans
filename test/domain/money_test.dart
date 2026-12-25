import 'package:flutter_test/flutter_test.dart';
import 'package:mollyfinans/domain/money.dart';

void main() {
  test('Türkçe yazılan tutarları kuruşa çevirir', () {
    expect(parseKurus('1.234,56'), 123456);
    expect(parseKurus('1234,5'), 123450);
    expect(parseKurus('1234.56'), 123456);
    expect(parseKurus('1.234'), 123400);
    expect(parseKurus('1.234.567,89'), 123456789);
    expect(parseKurus(' 99,90 ₺ '), 9990);
  });

  test('anlamsız, sıfır, eksi veya aşırı büyük tutarı reddeder', () {
    for (final s in ['', 'abc', '-5', '1,234,5', '0', '12.34,5', '1,234', '9999999999999999']) {
      expect(parseKurus(s), isNull, reason: s);
    }
  });

  test('tutarı Türkçe biçimde ve işaretiyle yazar', () {
    expect(formatKurus(123456), '1.234,56 ₺');
    expect(formatKurus(5), '0,05 ₺');
    expect(formatKurus(-5), '−0,05 ₺');
    expect(formatKurus(850000, signed: true), '+8.500,00 ₺');
    expect(formatKurus(-850000, signed: true), '−8.500,00 ₺');
    expect(formatKurus(0, signed: true), '0,00 ₺');
  });
}
