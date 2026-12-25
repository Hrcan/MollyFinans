import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:mollyfinans/domain/models.dart';
import 'package:mollyfinans/domain/schedule.dart';
import 'helpers.dart';

void main() {
  final today = DateTime(2026, 12, 25);
  final salary = item(
      id: 'maas', first: DateTime(2027, 1, 1), amount: 10000000, kind: EntryKind.income, isSubscription: false);

  test('aynı tür, tutar ve yakın tarihli tek seferlik işlem ödemeyle eşleşir', () {
    final e = entry('a', EntryKind.income, 10000000, DateTime(2027, 1, 1));
    final d = AppData(entries: [e], recurring: [salary]);
    expect(findMatchingEntry(d, salary, DateTime(2027, 1, 1))?.id, 'a');
    expect(findMatchingDue(d, e, today)?.item.id, 'maas');
  });

  test('farklı tutar, tür, uzak tarih veya bağlı işlem eşleşmez', () {
    final due = DateTime(2027, 1, 1);
    for (final e in [
      entry('a', EntryKind.income, 9999999, due),
      entry('b', EntryKind.expense, 10000000, due),
      entry('c', EntryKind.income, 10000000, DateTime(2027, 1, 9)),
      MoneyEntry(
          id: 'd', kind: EntryKind.income, amountKurus: 10000000, date: due,
          categoryId: 'maas', recurringId: 'baska', dueDate: due),
    ]) {
      expect(findMatchingEntry(AppData(entries: [e]), salary, due), isNull, reason: e.id);
    }
  });

  test('takip başlangıcından önceki vadeler gecikmiş sayılmaz, gün korunur', () {
    final r = item(first: DateTime(2026, 12, 10)).copyWith(trackedFrom: today);
    final dues = upcomingPayments(AppData(recurring: [r]), today).map((p) => p.due);
    expect(dues, [DateTime(2027, 1, 10)]);
    final back = RecurringItem.fromJson(
        jsonDecode(jsonEncode(r.toJson())) as Map<String, dynamic>);
    expect(back.trackedFrom, today);
    expect(r.copyWith(status: RecurringStatus.paused).trackedFrom, today);
  });
}
