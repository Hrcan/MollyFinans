/// Ay ve yıl toplamları.
library;

import 'models.dart';
import 'schedule.dart';

class MonthSummary {
  const MonthSummary(this.income, this.expense);
  final int income;
  final int expense;
  int get net => income - expense;
}

class YearSummary extends MonthSummary {
  const YearSummary(super.income, super.expense, this.monthCount);
  final int monthCount;
  int get averageNet => monthCount == 0 ? 0 : (net / monthCount).round();
  int get averageExpense => monthCount == 0 ? 0 : (expense / monthCount).round();
}

int _total(Iterable<MoneyEntry> entries, EntryKind kind) =>
    entries.where((e) => e.kind == kind).fold(0, (sum, e) => sum + e.amountKurus);

MonthSummary monthSummary(AppData data, int year, int month) {
  final list = data.entries.where((e) => e.date.year == year && e.date.month == month);
  return MonthSummary(_total(list, EntryKind.income), _total(list, EntryKind.expense));
}

/// Ortalama, kayıt tutulan ilk aydan [today] ayına (veya daha ileri tarihli son
/// kayda) kadar olan aylara bölünür; kullanım öncesi boş aylar sayılmaz.
YearSummary yearSummary(AppData data, int year, DateTime today) {
  final list = data.entries.where((e) => e.date.year == year).toList();
  if (list.isEmpty) return const YearSummary(0, 0, 0);
  final months = list.map((e) => e.date.month);
  final first = data.entries.any((e) => e.date.year < year)
      ? 1
      : months.reduce((a, b) => a < b ? a : b);
  var last = months.reduce((a, b) => a > b ? a : b);
  if (today.year > year) last = 12;
  if (today.year == year && today.month > last) last = today.month;
  return YearSummary(
      _total(list, EntryKind.income), _total(list, EntryKind.expense), last - first + 1);
}

/// Etkin aboneliklerin bugünkü fiyatlarla yıllık toplamı.
int activeSubscriptionsYearly(AppData data, DateTime on) => data.recurring
    .where((r) =>
        r.isSubscription && r.kind == EntryKind.expense && r.status == RecurringStatus.active)
    .fold(0, (sum, r) => sum + yearlyCostKurus(r, on));

/// Başlangıç bakiyesi ile bugüne kadarki tüm kayıtların sonucu.
int currentBalance(AppData data, DateTime today) => data.entries
    .where((e) => !e.date.isAfter(dateOnly(today)))
    .fold(data.openingBalanceKurus,
        (sum, e) => sum + (e.kind == EntryKind.income ? e.amountKurus : -e.amountKurus));
