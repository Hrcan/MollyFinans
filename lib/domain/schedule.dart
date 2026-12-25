/// Düzenli kayıtların vade ve maliyet hesapları.
library;

import 'models.dart';

/// [index]. vade. Her zaman ilk tarihten hesaplanır; böylece ayın 31'i
/// şubattan sonra 28'de takılı kalmaz.
DateTime occurrence(RecurringItem item, int index) {
  final f = item.firstDate;
  if (item.frequency == Frequency.weekly) {
    return DateTime(f.year, f.month, f.day + 7 * index);
  }
  final month = f.month + index * (12 ~/ item.frequency.timesPerYear);
  final lastDay = DateTime(f.year, month + 1, 0).day;
  return DateTime(f.year, month, f.day > lastDay ? lastDay : f.day);
}

/// [from] günü veya sonrasındaki ilk vade.
DateTime nextDue(RecurringItem item, DateTime from) {
  final day = dateOnly(from);
  var i = 0;
  while (occurrence(item, i).isBefore(day)) {
    i++;
  }
  return occurrence(item, i);
}

/// [on] günündeki fiyatla bir yıllık maliyet.
int yearlyCostKurus(RecurringItem item, DateTime on) =>
    item.priceOn(on) * item.frequency.timesPerYear;

class DuePayment {
  const DuePayment(this.item, this.due);
  final RecurringItem item;
  final DateTime due;
  int get amountKurus => item.priceOn(due);
}

/// Ödenmemiş vadeler: son [lookBack] günde gecikenler ve önümüzdeki [ahead] gün.
List<DuePayment> upcomingPayments(AppData data, DateTime today,
    {int ahead = 30, int lookBack = 31}) {
  final day = dateOnly(today);
  final start = DateTime(day.year, day.month, day.day - lookBack);
  final end = DateTime(day.year, day.month, day.day + ahead);
  final paid = {
    for (final e in data.entries)
      if (e.recurringId != null && e.dueDate != null) (e.recurringId, e.dueDate),
  };
  final result = <DuePayment>[];
  for (final item in data.recurring) {
    if (item.status != RecurringStatus.active) continue;
    // DEĞİŞİKLİK (2026-12-25): Takip başlangıcından önceki vadeler atlanıyor.
    // Neden: ödenmiş eski vadeler gecikmiş görünüyordu. ESKİ: var due = nextDue(item, start);
    final tracked = item.trackedFrom;
    var due = nextDue(item, tracked != null && tracked.isAfter(start) ? tracked : start);
    while (!due.isAfter(end)) {
      if (!paid.contains((item.id, due))) result.add(DuePayment(item, due));
      due = nextDue(item, DateTime(due.year, due.month, due.day + 1));
    }
  }
  return result..sort((a, b) => a.due.compareTo(b.due));
}

// DEĞİŞİKLİK (2026-12-25): Eşleştirme eklendi. Neden: aynı ödeme hem tek seferlik işlem
// hem düzenli kayıt olarak girilince iki kez sayılabiliyordu. ESKİ: eşleştirme yoktu.
bool _samePayment(MoneyEntry e, RecurringItem item, DateTime due) {
  final days = DateTime.utc(e.date.year, e.date.month, e.date.day)
      .difference(DateTime.utc(due.year, due.month, due.day))
      .inDays
      .abs();
  return e.recurringId == null &&
      e.kind == item.kind &&
      e.amountKurus == item.priceOn(due) &&
      days <= 7;
}

/// [due] ödemesi zaten elle girilmiş olabilecek işlem.
MoneyEntry? findMatchingEntry(AppData data, RecurringItem item, DateTime due) {
  for (final e in data.entries) {
    if (_samePayment(e, item, due)) return e;
  }
  return null;
}

/// [entry] işleminin karşılıyor olabileceği, ödenmemiş düzenli ödeme.
DuePayment? findMatchingDue(AppData data, MoneyEntry entry, DateTime today) {
  for (final p in upcomingPayments(data, today, ahead: 40)) {
    if (_samePayment(entry, p.item, p.due)) return p;
  }
  return null;
}
