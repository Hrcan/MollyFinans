import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mollyfinans/data/app_store.dart';
import 'package:mollyfinans/domain/models.dart';
import 'package:mollyfinans/state/app_controller.dart';
import 'package:mollyfinans/ui/app.dart';
import 'package:mollyfinans/ui/widgets.dart';
import '../domain/helpers.dart';
import '../state/app_controller_test.dart' show BrokenStore;

final today = DateTime(2027, 2, 20);

Future<AppController> open(WidgetTester t, AppStore store, {Size size = const Size(400, 900)}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  addTearDown(t.view.reset);
  final c = AppController(store, now: () => today);
  await c.load();
  await t.pumpWidget(MollyFinansApp(controller: c));
  await t.pumpAndSettle();
  return c;
}

AppData sample() => AppData(openingBalanceKurus: -99999999999, entries: [
      entry('a', EntryKind.income, 99999999999, today),
      entry('b', EntryKind.expense, 123456789, today),
    ], recurring: [
      item(),
      item(id: 'r2', status: RecurringStatus.paused),
      item(id: 'r3', isSubscription: false, kind: EntryKind.income),
    ]);

void main() {
  testWidgets('gider eklemek özeti günceller', (t) async {
    final c = await open(t, MemoryAppStore());
    await t.tap(find.byKey(const Key('add')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('amount')), '1.250,50');
    // DEĞİŞİKLİK (2026-12-25): Kategori artık hazır gelmiyor, nottan tahmin ediliyor.
    // ESKİ: not yazılmadan kaydediliyordu.
    await t.enterText(find.byKey(const Key('note')), 'elektrik');
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('save')));
    await t.pumpAndSettle();
    expect(c.data.entries.single.amountKurus, 125050);
    expect(c.data.entries.single.categoryId, 'fatura');
    expect(find.text('−1.250,50 ₺'), findsWidgets);
  });

  testWidgets('geçersiz tutar kaydedilmez ve açıklanır', (t) async {
    final c = await open(t, MemoryAppStore());
    await t.tap(find.byKey(const Key('add')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('amount')), 'abc');
    await t.tap(find.byKey(const Key('save')));
    await t.pumpAndSettle();
    expect(find.textContaining('Geçerli bir tutar'), findsOneWidget);
    expect(c.data.entries, isEmpty);
  });

  testWidgets('abonelik eklemek yıllık maliyeti gösterir', (t) async {
    final c = await open(t, MemoryAppStore());
    await t.tap(find.text('Abonelikler').last);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('add')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('name')), 'Müzik');
    await t.enterText(find.byKey(const Key('amount')), '100');
    await t.ensureVisible(find.byKey(const Key('save')));
    await t.tap(find.byKey(const Key('save')));
    await t.pumpAndSettle();
    expect(c.data.recurring.single.name, 'Müzik');
    expect(find.text('1.200,00 ₺'), findsWidgets);
  });

  testWidgets('yaklaşan ödeme ödendi olarak işaretlenir', (t) async {
    final c = await open(t, MemoryAppStore(AppData(recurring: [item(first: today)])),
        size: const Size(400, 1800)); // Uzun ekran: bütün satırlar çizilsin.
    await t.ensureVisible(find.text('Ödendi').first);
    await t.tap(find.text('Ödendi').first);
    await t.pumpAndSettle();
    expect(c.data.entries.single.recurringId, 'r1');
  });

  testWidgets('özetteki tutarlar sağda aynı hizada biter', (t) async {
    await open(t, MemoryAppStore(AppData(entries: [entry('a', EntryKind.income, 100, today)])));
    final rows = find.byType(AmountRow);
    for (var i = 0; i < 2; i++) {
      final row = t.getRect(rows.at(i));
      final money = t.getRect(find.descendant(of: rows.at(i), matching: find.byType(MoneyText)));
      expect(money.right, closeTo(row.right, 0.5));
    }
  });

  testWidgets('veri okunamazsa boş ekran yerine hata çıkar', (t) async {
    await open(t, BrokenStore());
    expect(find.textContaining('Kayıtların okunamadı'), findsOneWidget);
    expect(find.byKey(const Key('add')), findsNothing);
  });

  for (final width in [360.0, 800.0, 1280.0]) {
    for (final scale in [1.0, 1.5]) {
      testWidgets('$width px ve $scale kat yazıda taşma olmaz', (t) async {
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        await open(t, MemoryAppStore(sample()), size: Size(width, 780));
        for (final tab in ['İşlemler', 'Abonelikler', 'Ayarlar', 'Özet']) {
          await t.tap(find.text(tab).last);
          await t.pumpAndSettle();
          expect(t.takeException(), isNull, reason: tab);
          if (tab == 'İşlemler' || tab == 'Abonelikler') {
            await t.tap(find.byKey(const Key('add')));
            await t.pumpAndSettle();
            expect(t.takeException(), isNull, reason: '$tab formu');
            await t.tap(find.byKey(const Key('close')));
            await t.pumpAndSettle();
          }
        }
      });
    }
  }

  testWidgets('kategori seçilmeden kaydedilmez', (t) async {
    final c = await open(t, MemoryAppStore());
    await t.tap(find.byKey(const Key('add')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('amount')), '100');
    await t.tap(find.byKey(const Key('save')));
    await t.pumpAndSettle();
    expect(find.text('Bir kategori seç'), findsOneWidget);
    expect(c.data.entries, isEmpty);
  });

  testWidgets('Kaydet ve yeni ekle formu açık tutar ve temizler', (t) async {
    final c = await open(t, MemoryAppStore());
    await t.tap(find.byKey(const Key('add')));
    await t.pumpAndSettle();
    for (final note in ['elektrik', 'market']) {
      await t.enterText(find.byKey(const Key('amount')), '100');
      await t.enterText(find.byKey(const Key('note')), note);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('saveAndNew')));
      await t.pumpAndSettle();
      expect(find.text('100'), findsNothing);
    }
    expect(c.data.entries.map((e) => e.categoryId), ['fatura', 'market']);
    expect(find.byKey(const Key('save')), findsOneWidget);
  });

  testWidgets('klavye açıkken Kaydet görünür kalır', (t) async {
    await open(t, MemoryAppStore(), size: const Size(400, 850));
    await t.tap(find.byKey(const Key('add')));
    await t.pumpAndSettle();
    t.view.viewInsets = const FakeViewPadding(bottom: 380);
    await t.pumpAndSettle();
    expect(t.getRect(find.byKey(const Key('save'))).bottom, lessThanOrEqualTo(850 - 380));
    expect(t.takeException(), isNull);
  });

  testWidgets('ekleme düğmesi listenin üstünü kapatmaz', (t) async {
    await open(t, MemoryAppStore(sample()));
    expect(t.getRect(find.byType(ListView).first).bottom,
        lessThanOrEqualTo(t.getRect(find.byKey(const Key('add'))).top));
  });

  testWidgets('Geldi denince eş işlem sorulur ve ikinci kez sayılmaz', (t) async {
    final salary = item(id: 'maas', first: today, kind: EntryKind.income, isSubscription: false);
    final c = await open(t,
        MemoryAppStore(AppData(entries: [entry('a', EntryKind.income, 10000, today)], recurring: [salary])),
        size: const Size(400, 1800));
    await t.ensureVisible(find.text('Geldi').first);
    await t.tap(find.text('Geldi').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Evet, aynı işlem'));
    await t.pumpAndSettle();
    expect(c.data.entries, hasLength(1));
    expect(c.data.entries.single.recurringId, 'maas');
  });

  testWidgets('geçmiş tarihli abonelik ödendiyse gecikmiş görünmez', (t) async {
    final c = await open(t, MemoryAppStore(AppData(recurring: [item(first: DateTime(2027, 2, 10))])));
    await t.tap(find.text('Abonelikler').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Deneme'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('save')));
    await t.pumpAndSettle();
    await t.tap(find.text('Evet, ödendi'));
    await t.pumpAndSettle();
    expect(c.data.recurring.single.trackedFrom, today);
    await t.tap(find.text('Özet'));
    await t.pumpAndSettle();
    expect(find.textContaining('gecikti'), findsNothing);
  });

  testWidgets('ileri tarihli işlem son işlemlerden ayrı durur', (t) async {
    await open(t, MemoryAppStore(AppData(entries: [entry('a', EntryKind.income, 100, DateTime(2027, 3, 1))])),
        size: const Size(400, 1800));
    expect(find.text('İleri tarihli işlemler'), findsOneWidget);
    expect(find.byType(EntryTile), findsOneWidget);
  });
}
