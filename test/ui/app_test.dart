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
    await t.tap(find.byKey(const Key('save')));
    await t.pumpAndSettle();
    expect(c.data.entries.single.amountKurus, 125050);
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
    final c = await open(t, MemoryAppStore(AppData(recurring: [item(first: today)])));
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
}
