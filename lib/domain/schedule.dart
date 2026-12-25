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
    var due = nextDue(item, start);
    while (!due.isAfter(end)) {
      if (!paid.contains((item.id, due))) result.add(DuePayment(item, due));
      due = nextDue(item, DateTime(due.year, due.month, due.day + 1));
    }
  }
  return result..sort((a, b) => a.due.compareTo(b.due));
}
