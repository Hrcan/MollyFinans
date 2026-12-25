import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mollyfinans/ui/amount_formatter.dart';
import 'package:mollyfinans/ui/category_guess.dart';
import 'package:mollyfinans/domain/models.dart';

/// Tuşlara tek tek basılmış gibi yazar; "<" silme tuşudur.
String type(String keys) {
  final f = AmountFormatter();
  var v = TextEditingValue.empty;
  for (final k in keys.split('')) {
    final c = v.selection.end < 0 ? v.text.length : v.selection.end;
    final next = k == '<'
        ? TextEditingValue(
            text: v.text.substring(0, c - 1) + v.text.substring(c),
            selection: TextSelection.collapsed(offset: c - 1))
        : TextEditingValue(
            text: v.text.substring(0, c) + k + v.text.substring(c),
            selection: TextSelection.collapsed(offset: c + 1));
    v = f.formatEditUpdate(v, next);
  }
  return v.text;
}

void main() {
  test('yazarken binlik nokta eklenir', () {
    expect(type('100000'), '100.000');
    expect(type('1234567,89'), '1.234.567,89');
    expect(type('0,5'), '0,5');
    expect(type('007'), '7');
    expect(type(',5'), '0,5');
  });
  test('nokta hem ondalık hem binlik niyetiyle yazılabilir', () {
    expect(type('12.50'), '12,50');
    expect(type('3.000'), '3.000');
    expect(type('3.0000'), '30.000');
  });
  test('üçüncü kuruş hanesi ve ikinci virgül kabul edilmez', () {
    expect(type('1,234'), '1,23');
    expect(type('1,2,3'), '1,23');
  });
  test('silme tuşu noktada takılmaz', () {
    expect(type('1234<'), '123');
    expect(type('1234<<<<'), '');
  });
  test('yapıştırılan tutar biçimlenir, anlamsız metin alınmaz', () {
    TextEditingValue paste(String s) => AmountFormatter().formatEditUpdate(
        TextEditingValue.empty,
        TextEditingValue(text: s, selection: TextSelection.collapsed(offset: s.length)));
    expect(paste('1234.56').text, '1.234,56');
    expect(paste('1.250,50').text, '1.250,50');
    expect(paste('3000').text, '3.000');
    expect(paste('abc').text, '');
  });
  test('addan kategori tahmin edilir', () {
    expect(guessCategory('doğalgaz', EntryKind.expense), 'fatura');
    expect(guessCategory('ELEKTRİK faturası', EntryKind.expense), 'fatura');
    expect(guessCategory('İnternet 1', EntryKind.expense), 'fatura');
    expect(guessCategory('Cep2', EntryKind.expense), 'fatura');
    expect(guessCategory('Claude', EntryKind.expense), 'eglence');
    expect(guessCategory('drive', EntryKind.expense), 'eglence');
    expect(guessCategory('Maaş', EntryKind.income), 'maas');
    expect(guessCategory('Maaş', EntryKind.expense), isNull);
    expect(guessCategory('suluk', EntryKind.expense), isNull);
    expect(guessCategory('', EntryKind.expense), isNull);
  });
}
