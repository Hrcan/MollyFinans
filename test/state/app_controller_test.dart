import 'package:flutter_test/flutter_test.dart';
import 'package:mollyfinans/data/app_store.dart';
import 'package:mollyfinans/domain/models.dart';
import 'package:mollyfinans/domain/schedule.dart';
import 'package:mollyfinans/state/app_controller.dart';
import '../domain/helpers.dart';

class FailingStore extends MemoryAppStore {
  @override
  Future<void> save(AppData value) async => throw Exception('disk dolu');
}

class BrokenStore extends MemoryAppStore {
  @override
  Future<AppData> load() async => throw const BackupFormatException('bozuk');
}

void main() {
  final today = DateTime(2027, 2, 20);
  Future<AppController> ready(AppStore s) async {
    final c = AppController(s, now: () => today);
    await c.load();
    return c;
  }

  test('aynı vade iki kez ödendi denince tek işlem oluşur', () async {
    final store = MemoryAppStore(AppData(recurring: [item()]));
    final c = await ready(store);
    final due = DateTime(2027, 2, 28);
    await Future.wait([c.markPaid(item(), due), c.markPaid(item(), due)]);
    expect(store.data.entries, hasLength(1));
    expect(store.data.entries.single.amountKurus, 10000);
    expect(upcomingPayments(c.data, today).map((p) => p.due), isNot(contains(due)));
  });

  test('ödeme silinince vade yeniden görünür', () async {
    final c = await ready(MemoryAppStore(AppData(recurring: [item()])));
    await c.markPaid(item(), DateTime(2027, 2, 28));
    await c.deleteEntry(c.data.entries.single.id);
    expect(upcomingPayments(c.data, today).map((p) => p.due), contains(DateTime(2027, 2, 28)));
  });

  test('kayıt başarısızsa eski veri kalır ve hata bildirilir', () async {
    final c = await ready(FailingStore());
    final ok = await c.addEntry(entry('a', EntryKind.income, 100, today));
    expect(ok, isFalse);
    expect(c.data.entries, isEmpty);
    expect(c.saveFailed, isTrue);
  });

  test('veri okunamazsa kayıt yapılmaz', () async {
    final store = BrokenStore();
    final c = await ready(store);
    expect(c.loadFailed, isTrue);
    expect(await c.addEntry(entry('a', EntryKind.income, 100, today)), isFalse);
    expect(store.data.entries, isEmpty);
  });

  test('fiyat değişince eski fiyat geçmişte kalır', () async {
    final c = await ready(MemoryAppStore(AppData(recurring: [item()])));
    await c.changePrice('r1', 15000);
    final r = c.data.recurring.single;
    expect(r.priceOn(DateTime(2027, 2, 19)), 10000);
    expect(r.priceOn(today), 15000);
  });
}
