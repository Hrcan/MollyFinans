import 'package:flutter_test/flutter_test.dart';
import 'package:mollyfinans/domain/models.dart';
import 'package:mollyfinans/domain/schedule.dart';
import 'helpers.dart';

void main() {
  test("ayın 31'i kısa ayda son güne düşer, sonra 31'e döner", () {
    expect(occurrence(item(), 1), DateTime(2027, 2, 28));
    expect(occurrence(item(), 2), DateTime(2027, 3, 31));
  });

  test('29 Şubat yıllık kaydı artık yılda 29 Şubat kalır', () {
    final leap = item(frequency: Frequency.yearly, first: DateTime(2028, 2, 29));
    expect(occurrence(leap, 1), DateTime(2029, 2, 28));
    expect(occurrence(leap, 4), DateTime(2032, 2, 29));
  });

  test('haftalık vade yaz saati geçişinde de tam gün kalır', () {
    final weekly = item(frequency: Frequency.weekly, first: DateTime(2027, 3, 25));
    expect(occurrence(weekly, 1), DateTime(2027, 4, 1));
  });

  test('sıradaki vade verilen günü de kapsar', () {
    expect(nextDue(item(), DateTime(2027, 2, 28)), DateTime(2027, 2, 28));
    expect(nextDue(item(), DateTime(2027, 3, 1)), DateTime(2027, 3, 31));
    expect(nextDue(item(), DateTime(2026, 5, 1)), DateTime(2027, 1, 31));
  });

  test('yıllık maliyet sıklığa göre hesaplanır', () {
    final on = DateTime(2027, 6, 1);
    final expected = {
      Frequency.weekly: 520000,
      Frequency.monthly: 120000,
      Frequency.quarterly: 40000,
      Frequency.semiannual: 20000,
      Frequency.yearly: 10000,
    };
    expected.forEach((f, v) => expect(yearlyCostKurus(item(frequency: f), on), v));
  });

  test('yeni fiyat yürürlük tarihinden önceyi değiştirmez', () {
    final i = item(prices: [
      PriceChange(from: DateTime(2027, 6, 1), amountKurus: 15000),
      PriceChange(from: DateTime(2027, 1, 31), amountKurus: 10000),
    ]);
    expect(i.priceOn(DateTime(2027, 5, 31)), 10000);
    expect(i.priceOn(DateTime(2027, 6, 1)), 15000);
    expect(i.priceOn(DateTime(2026, 1, 1)), 10000);
  });
}
