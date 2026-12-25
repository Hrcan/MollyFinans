import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:mollyfinans/domain/models.dart';
import 'helpers.dart';

void main() {
  test('veri JSON olarak yazılıp okununca değişmez', () {
    final d = AppData(
      openingBalanceKurus: -250000,
      entries: [
        MoneyEntry(
          id: 'x',
          kind: EntryKind.expense,
          amountKurus: 9990,
          date: DateTime(2027, 2, 28),
          categoryId: 'eglence',
          note: 'Ğüşiöç "not"',
          recurringId: 'r1',
          dueDate: DateTime(2027, 2, 28),
        ),
      ],
      recurring: [item()],
      themeMode: AppTheme.dark,
    );
    final json = jsonEncode(d.toJson());
    final back = AppData.fromJson(jsonDecode(json) as Map<String, dynamic>);
    expect(jsonEncode(back.toJson()), json);
    expect(back.entries.single.date, DateTime(2027, 2, 28));
    expect(json, contains('"2027-02-28"'));
  });
}
