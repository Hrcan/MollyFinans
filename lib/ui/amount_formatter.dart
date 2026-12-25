import 'package:flutter/services.dart';
import '../domain/money.dart';

final _notAmount = RegExp(r'[^0-9,]');

/// Tutar yazılırken binlik noktaları koyar. Her alan için ayrı örnek kullanılır.
///
/// Elle yazılan nokta önce kuruş ayracı sayılır; ardından üç hane gelirse
/// binlik nokta olduğu anlaşılır ("3.000" üç bin olur, 3 lira olmaz).
class AmountFormatter extends TextInputFormatter {
  bool _commaFromDot = false;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final text = newValue.text;
    if (text.isEmpty) {
      _commaFromDot = false;
      return newValue;
    }
    final added = text.length - oldValue.text.length;
    if (added > 1) return _paste(oldValue, text);

    final cursor = newValue.selection.end < 0 ? text.length : newValue.selection.end;
    var left = text.substring(0, cursor);
    final right = text.substring(cursor);
    if (added == 1 && (left.endsWith('.') || left.endsWith(','))) {
      if (oldValue.text.contains(',')) return oldValue;
      _commaFromDot = left.endsWith('.');
      left = '${left.substring(0, left.length - 1)},';
    }
    left = left.replaceAll(_notAmount, '');
    var all = left + right.replaceAll(_notAmount, '');
    if (','.allMatches(all).length > 1) return oldValue;

    var comma = all.indexOf(',');
    if (comma < 0) _commaFromDot = false;
    if (comma >= 0 && all.length - comma - 1 > 2) {
      if (!_commaFromDot || all.length - comma - 1 != 3) return oldValue;
      all = all.replaceFirst(',', '');
      left = left.replaceFirst(',', '');
      comma = -1;
      _commaFromDot = false;
    }
    if (all.startsWith(',')) {
      all = '0$all';
      left = '0$left';
    }
    while (RegExp(r'^0\d').hasMatch(all)) {
      all = all.substring(1);
      if (left.isNotEmpty) left = left.substring(1);
    }
    comma = all.indexOf(',');
    final lira = comma < 0 ? all : all.substring(0, comma);
    if (lira.length > 10) return oldValue;
    final result = _group(lira) + (comma < 0 ? '' : all.substring(comma));

    // İmleç, solundaki rakam sayısı değişmeyecek biçimde yerleştirilir.
    var offset = 0;
    for (var seen = 0; seen < left.length && offset < result.length; offset++) {
      if (result[offset] != '.') seen++;
    }
    return TextEditingValue(text: result, selection: TextSelection.collapsed(offset: offset));
  }

  TextEditingValue _paste(TextEditingValue oldValue, String text) {
    final kurus = parseKurus(text);
    if (kurus == null) return oldValue;
    _commaFromDot = false;
    var result = formatPlain(kurus);
    if (kurus % 100 == 0 && !text.contains(',')) result = result.substring(0, result.length - 3);
    return TextEditingValue(
        text: result, selection: TextSelection.collapsed(offset: result.length));
  }

  String _group(String digits) =>
      digits.replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]}.');
}
