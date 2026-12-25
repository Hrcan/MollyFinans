/// Tutarlar her yerde kuruş (tam sayı) olarak tutulur; yuvarlama hatası oluşmaz.
library;

final _comma = RegExp(r'^(\d{1,3}(?:\.\d{3})+|\d+)(?:,(\d{1,2}))?$');
final _dotDecimal = RegExp(r'^(\d+)\.(\d{1,2})$');

/// Tek kayıt için üst sınır: 1 milyar ₺.
const maxKurus = 100000000000;

/// Yazılan tutarı kuruşa çevirir; geçersiz, sıfır veya eksi ise null döner.
int? parseKurus(String text) {
  final s = text.replaceAll('₺', '').replaceAll(RegExp(r'\s'), '');
  final m = _comma.firstMatch(s) ?? _dotDecimal.firstMatch(s);
  if (m == null) return null;
  final lira = int.tryParse(m[1]!.replaceAll('.', ''));
  if (lira == null || lira > maxKurus ~/ 100) return null;
  final kurus = lira * 100 + int.parse((m[2] ?? '').padRight(2, '0'));
  return kurus == 0 || kurus > maxKurus ? null : kurus;
}

/// Kuruşu "1.234,56 ₺" biçiminde yazar. [signed] ise artıya da işaret koyar.
String formatKurus(int kurus, {bool signed = false}) {
  final sign = kurus < 0 ? '−' : (signed && kurus > 0 ? '+' : '');
  return '$sign${formatPlain(kurus.abs())} ₺';
}

/// Simgesiz ve işaretsiz tutar; formlarda düzenleme için kullanılır.
String formatPlain(int kurus) {
  final lira = (kurus ~/ 100)
      .toString()
      .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]}.');
  return '$lira,${(kurus % 100).toString().padLeft(2, '0')}';
}
