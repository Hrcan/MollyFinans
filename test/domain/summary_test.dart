import 'package:flutter_test/flutter_test.dart';
import 'package:mollyfinans/domain/models.dart';
import 'package:mollyfinans/domain/summary.dart';
import 'helpers.dart';

void main() {
  final data = AppData(entries: [
    entry('a', EntryKind.income, 100000, DateTime(2027, 2, 1)),
    entry('b', EntryKind.expense, 30000, DateTime(2027, 2, 28)),
    entry('c', EntryKind.expense, 10000, DateTime(2027, 3, 1)),
    entry('d', EntryKind.expense, 99900, DateTime(2026, 12, 31)),
  ]);

  test('ay toplamı yalnızca o ayı sayar', () {
    final s = monthSummary(data, 2027, 2);
    expect([s.income, s.expense, s.net], [100000, 30000, 70000]);
  });

  test('yıllık ortalama ilk kayıttan bugüne kadarki aylara bölünür', () {
    final s = yearSummary(data, 2027, DateTime(2027, 3, 15));
    expect([s.income, s.expense, s.net], [100000, 40000, 60000]);
    expect(s.monthCount, 3); // Önceki yıldan kayıt var: Ocak dahil
    expect(s.averageNet, 20000);
  });

  test('kayıt yıl içinde başladıysa önceki boş aylar ortalamayı düşürmez', () {
    final d = AppData(entries: [entry('a', EntryKind.income, 90000, DateTime(2027, 5, 9))]);
    expect(yearSummary(d, 2027, DateTime(2027, 6, 1)).monthCount, 2);
  });

  test('ileri tarihli kayıt olduğunda o ay da ortalamaya girer', () {
    final d = AppData(entries: [
      entry('a', EntryKind.income, 90000, DateTime(2027, 5, 9)),
      entry('b', EntryKind.income, 90000, DateTime(2027, 7, 9)),
    ]);
    expect(yearSummary(d, 2027, DateTime(2027, 6, 1)).monthCount, 3);
  });

  test('kayıt yokken sıfıra bölmez', () {
    final s = yearSummary(AppData(), 2027, DateTime(2027, 3, 15));
    expect([s.net, s.averageNet, s.monthCount], [0, 0, 0]);
  });

  test('yalnızca etkin gider abonelikleri yıllık toplama girer', () {
    final d = AppData(recurring: [
      item(id: '1'),
      item(id: '2', status: RecurringStatus.paused),
      item(id: '3', status: RecurringStatus.cancelled),
      item(id: '4', isSubscription: false),
      item(id: '5', kind: EntryKind.income),
    ]);
    expect(activeSubscriptionsYearly(d, DateTime(2027, 3, 1)), 120000);
  });
}
