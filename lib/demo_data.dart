import 'domain/models.dart';

/// Yalnızca tarayıcı önizlemesinde kullanılan uydurma örnek veri.
AppData demoData(DateTime today) {
  DateTime day(int offset) => DateTime(today.year, today.month, today.day + offset);
  var n = 0;
  MoneyEntry e(EntryKind k, int lira, int offset, String category, [String note = '']) =>
      MoneyEntry(
          id: 'ornek${n++}',
          kind: k,
          amountKurus: lira * 100,
          date: day(offset),
          categoryId: category,
          note: note);
  RecurringItem r(String name, int kurus, int offset, String category,
          {Frequency frequency = Frequency.monthly,
          bool sub = true,
          EntryKind kind = EntryKind.expense,
          RecurringStatus status = RecurringStatus.active}) =>
      RecurringItem(
          id: 'ornek${n++}',
          name: name,
          kind: kind,
          isSubscription: sub,
          frequency: frequency,
          firstDate: day(offset),
          prices: [PriceChange(from: day(offset), amountKurus: kurus)],
          categoryId: category,
          status: status);
  return AppData(openingBalanceKurus: 1200000, entries: [
    e(EntryKind.income, 45000, -20, 'maas'),
    e(EntryKind.expense, 15000, -19, 'konut', 'Kira'),
    e(EntryKind.expense, 2340, -6, 'market'),
    e(EntryKind.expense, 860, -3, 'yeme', 'Arkadaşlarla yemek'),
    e(EntryKind.expense, 1275, -1, 'fatura', 'Elektrik'),
    e(EntryKind.income, 45000, -50, 'maas'),
    e(EntryKind.expense, 38500, -48, 'diger'),
  ], recurring: [
    r('Örnek Video', 22999, 3, 'eglence'),
    r('Örnek Müzik', 9999, 8, 'eglence'),
    r('Örnek Bulut', 129900, 21, 'eglence', frequency: Frequency.yearly),
    r('Örnek Spor', 75000, 12, 'saglik', status: RecurringStatus.cancelled),
    r('Kira', 1500000, 11, 'konut', sub: false),
    r('Maaş', 4500000, 10, 'maas', sub: false, kind: EntryKind.income),
  ]);
}
