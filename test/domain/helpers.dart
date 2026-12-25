import 'package:mollyfinans/domain/models.dart';

RecurringItem item({
  String id = 'r1',
  Frequency frequency = Frequency.monthly,
  DateTime? first,
  int amount = 10000,
  RecurringStatus status = RecurringStatus.active,
  EntryKind kind = EntryKind.expense,
  bool isSubscription = true,
  List<PriceChange>? prices,
}) {
  final start = first ?? DateTime(2027, 1, 31);
  return RecurringItem(
    id: id,
    name: 'Deneme',
    kind: kind,
    isSubscription: isSubscription,
    frequency: frequency,
    firstDate: start,
    prices: prices ?? [PriceChange(from: start, amountKurus: amount)],
    categoryId: 'eglence',
    status: status,
  );
}

MoneyEntry entry(String id, EntryKind kind, int amount, DateTime date) => MoneyEntry(
      id: id,
      kind: kind,
      amountKurus: amount,
      date: date,
      categoryId: 'diger',
    );
