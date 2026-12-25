const _months = [
  'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', //
  'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
];

String monthName(int month) => _months[month - 1];
String formatDate(DateTime d) => '${d.day} ${monthName(d.month)} ${d.year}';

/// Vadeyi bugüne göre anlatır.
String describeDue(DateTime due, DateTime today) {
  final days = DateTime.utc(due.year, due.month, due.day)
      .difference(DateTime.utc(today.year, today.month, today.day))
      .inDays;
  return switch (days) {
    0 => 'Bugün',
    1 => 'Yarın',
    < 0 => '${-days} gün gecikti',
    _ => '$days gün sonra',
  };
}
