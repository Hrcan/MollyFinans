import '../domain/models.dart';
import 'categories.dart';
import 'format.dart';

/// Ad veya nottaki kelimelerin karşılık geldiği kategoriler.
const _words = {
  'market': ['market', 'migros', 'bim', 'a101', 'şok', 'manav', 'kasap', 'bakkal', 'carrefour'],
  'konut': ['kira', 'aidat', 'konut'],
  'fatura': ['elektrik', 'doğalgaz', 'dogalgaz', 'su', 'fatura', 'internet', 'telefon', 'cep', 'gsm',
    'turkcell', 'vodafone', 'telekom'],
  'ulasim': ['benzin', 'mazot', 'yakıt', 'otobüs', 'metro', 'taksi', 'otopark', 'akbil', 'istanbulkart'],
  'yeme': ['yemek', 'kahve', 'restoran', 'lokanta', 'kafe', 'getir', 'yemeksepeti'],
  'eglence': ['müzik', 'muzik', 'video', 'netflix', 'spotify', 'youtube', 'disney', 'claude', 'chatgpt', 'drive', 'google', 'icloud',
    'sinema', 'oyun', 'exxen', 'blutv', 'gain', 'prime'],
  'saglik': ['eczane', 'ilaç', 'doktor', 'hastane', 'diş', 'spor'],
  'giyim': ['giyim', 'ayakkabı', 'elbise'],
  'borc': ['kredi', 'borç', 'taksit'],
  'maas': ['maaş', 'maas', 'aylık'],
  'ek_gelir': ['prim', 'ikramiye', 'freelance'],
};

/// Yazılan metinden kategori tahmin eder; emin değilse null döner.
/// Kısa kelimeler tam eşleşir ("su" kelimesi "suluk" ile karışmaz).
String? guessCategory(String text, EntryKind kind) {
  final tokens = foldTurkish(text).split(RegExp(r'[^\p{L}\p{N}]+', unicode: true));
  for (final c in categories.where((c) => c.kind == kind)) {
    for (final word in _words[c.id] ?? const <String>[]) {
      final w = foldTurkish(word);
      for (final token in tokens) {
        final base = token.replaceAll(RegExp(r'\d+$'), '');
        if (token == w || base == w || (w.length > 4 && token.startsWith(w))) return c.id;
      }
    }
  }
  return null;
}
