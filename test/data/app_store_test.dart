import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:mollyfinans/data/app_store.dart';
import 'package:mollyfinans/data/file_app_store.dart';
import 'package:mollyfinans/domain/models.dart';

void main() {
  late Directory dir;
  File file(String name) => File('${dir.path}/$name');
  setUp(() => dir = Directory.systemTemp.createTempSync('mollyfinans_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('dosya yoksa boş veriyle başlar', () async {
    expect((await FileAppStore(dir).load()).openingBalanceKurus, 0);
  });

  test('kaydedilen veri yeniden açılınca gelir', () async {
    await FileAppStore(dir).save(AppData(openingBalanceKurus: 42));
    expect((await FileAppStore(dir).load()).openingBalanceKurus, 42);
  });

  test('ana dosya bozuksa önceki kopyayı okur', () async {
    final s = FileAppStore(dir);
    await s.save(AppData(openingBalanceKurus: 1));
    await s.save(AppData(openingBalanceKurus: 2));
    file('data.json').writeAsStringSync('{"yarım');
    expect((await FileAppStore(dir).load()).openingBalanceKurus, 1);
  });

  test('ana dosya bozukken yapılan kayıt sağlam önceki kopyayı ezmez', () async {
    final s = FileAppStore(dir);
    await s.save(AppData(openingBalanceKurus: 1));
    await s.save(AppData(openingBalanceKurus: 2));
    file('data.json').writeAsStringSync('bozuk');
    final again = FileAppStore(dir);
    await again.save(await again.load());
    file('data.json').writeAsStringSync('bozuk');
    expect((await FileAppStore(dir).load()).openingBalanceKurus, 1);
  });

  test('taşıma arasında kesilirse önceki kopyayı okur', () async {
    file('data.previous.json').writeAsStringSync(encodeBackup(AppData(openingBalanceKurus: 7)));
    expect((await FileAppStore(dir).load()).openingBalanceKurus, 7);
  });

  test('iki kopya da bozuksa hata verir ve dosyaları silmez', () async {
    file('data.json').writeAsStringSync('bozuk1');
    file('data.previous.json').writeAsStringSync('bozuk2');
    await expectLater(FileAppStore(dir).load(), throwsA(isA<BackupFormatException>()));
    expect(file('data.json').readAsStringSync(), 'bozuk1');
    expect(file('data.previous.json').readAsStringSync(), 'bozuk2');
  });

  test('art arda kayıtlarda son veri kalır', () async {
    final s = FileAppStore(dir);
    await Future.wait([for (var i = 1; i <= 20; i++) s.save(AppData(openingBalanceKurus: i))]);
    expect((await FileAppStore(dir).load()).openingBalanceKurus, 20);
  });

  test('geçersiz veya daha yeni yedeği reddeder', () {
    final newer = AppData().toJson()..['schemaVersion'] = 99;
    for (final s in ['{}', 'abc', '[]', jsonEncode(newer), '{"schemaVersion":1}']) {
      expect(() => decodeBackup(s), throwsA(isA<BackupFormatException>()), reason: s);
    }
  });
}
