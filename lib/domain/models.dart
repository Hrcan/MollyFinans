/// Uygulamanın veri modelleri ve JSON dönüşümleri.
library;

enum EntryKind { income, expense }

enum Frequency {
  weekly('Haftalık', 52),
  monthly('Aylık', 12),
  quarterly('3 aylık', 4),
  semiannual('6 aylık', 2),
  yearly('Yıllık', 1);

  const Frequency(this.label, this.timesPerYear);
  final String label;
  final int timesPerYear;
}

enum RecurringStatus { active, paused, cancelled }

enum AppTheme { system, light, dark }

/// Saat bilgisini atar; tarihler yalnızca gün olarak kullanılır.
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String _dateToJson(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime _dateFromJson(Object? v) => dateOnly(DateTime.parse(v as String));

class MoneyEntry {
  const MoneyEntry({
    required this.id,
    required this.kind,
    required this.amountKurus,
    required this.date,
    required this.categoryId,
    this.note = '',
    this.recurringId,
    this.dueDate,
  });

  final String id;
  final EntryKind kind;
  final int amountKurus;
  final DateTime date;
  final String categoryId;
  final String note;

  /// Düzenli bir kaydın ödemesiyse o kaydın kimliği ve karşıladığı vade.
  final String? recurringId;
  final DateTime? dueDate;

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'amountKurus': amountKurus,
        'date': _dateToJson(date),
        'categoryId': categoryId,
        'note': note,
        if (recurringId != null) 'recurringId': recurringId,
        if (dueDate != null) 'dueDate': _dateToJson(dueDate!),
      };

  factory MoneyEntry.fromJson(Map<String, dynamic> j) => MoneyEntry(
        id: j['id'] as String,
        kind: EntryKind.values.byName(j['kind'] as String),
        amountKurus: j['amountKurus'] as int,
        date: _dateFromJson(j['date']),
        categoryId: j['categoryId'] as String,
        note: j['note'] as String? ?? '',
        recurringId: j['recurringId'] as String?,
        dueDate: j['dueDate'] == null ? null : _dateFromJson(j['dueDate']),
      );
}

/// Bir fiyatın hangi tarihten itibaren geçerli olduğu.
class PriceChange {
  const PriceChange({required this.from, required this.amountKurus});
  final DateTime from;
  final int amountKurus;

  Map<String, dynamic> toJson() => {'from': _dateToJson(from), 'amountKurus': amountKurus};

  factory PriceChange.fromJson(Map<String, dynamic> j) =>
      PriceChange(from: _dateFromJson(j['from']), amountKurus: j['amountKurus'] as int);
}

class RecurringItem {
  RecurringItem({
    required this.id,
    required this.name,
    required this.kind,
    required this.isSubscription,
    required this.frequency,
    required this.firstDate,
    required List<PriceChange> prices,
    required this.categoryId,
    this.status = RecurringStatus.active,
    this.trackedFrom,
  }) : prices = List.unmodifiable([...prices]..sort((a, b) => a.from.compareTo(b.from))) {
    if (prices.isEmpty) throw const FormatException('Düzenli kaydın fiyatı yok');
  }

  final String id;
  final String name;
  final EntryKind kind;
  final bool isSubscription;
  final Frequency frequency;
  final DateTime firstDate;

  /// Tarihe göre sıralı fiyat geçmişi; hiçbir zaman boş değildir.
  final List<PriceChange> prices;
  final String categoryId;
  final RecurringStatus status;

  // DEĞİŞİKLİK (2026-12-25): trackedFrom alanı eklendi. Neden: geçmiş tarih seçilen yeni
  // abonelik "15 gün gecikti" görünüyordu. ESKİ: bu alan yoktu; alanı olmayan veri de okunur.
  /// Bu günden önceki vadeler takip edilmez; ödeme günü yine [firstDate]'ten gelir.
  final DateTime? trackedFrom;

  /// Verilen gündeki fiyat; ilk fiyattan öncesi için ilk fiyat kullanılır.
  int priceOn(DateTime day) =>
      prices.lastWhere((p) => !p.from.isAfter(day), orElse: () => prices.first).amountKurus;

  RecurringItem copyWith({RecurringStatus? status, DateTime? trackedFrom}) => RecurringItem(
        id: id,
        name: name,
        kind: kind,
        isSubscription: isSubscription,
        frequency: frequency,
        firstDate: firstDate,
        prices: prices,
        categoryId: categoryId,
        status: status ?? this.status,
        trackedFrom: trackedFrom ?? this.trackedFrom,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'kind': kind.name,
        'isSubscription': isSubscription,
        'frequency': frequency.name,
        'firstDate': _dateToJson(firstDate),
        'prices': [for (final p in prices) p.toJson()],
        'categoryId': categoryId,
        'status': status.name,
        if (trackedFrom != null) 'trackedFrom': _dateToJson(trackedFrom!),
      };

  factory RecurringItem.fromJson(Map<String, dynamic> j) => RecurringItem(
        id: j['id'] as String,
        name: j['name'] as String,
        kind: EntryKind.values.byName(j['kind'] as String),
        isSubscription: j['isSubscription'] as bool,
        frequency: Frequency.values.byName(j['frequency'] as String),
        firstDate: _dateFromJson(j['firstDate']),
        prices: [
          for (final p in j['prices'] as List) PriceChange.fromJson(p as Map<String, dynamic>),
        ],
        categoryId: j['categoryId'] as String,
        status: RecurringStatus.values.byName(j['status'] as String),
        trackedFrom: j['trackedFrom'] == null ? null : _dateFromJson(j['trackedFrom']),
      );
}

/// Saklanan ve yedeklenen verinin tamamı.
class AppData {
  AppData({
    this.openingBalanceKurus = 0,
    List<MoneyEntry> entries = const [],
    List<RecurringItem> recurring = const [],
    this.themeMode = AppTheme.system,
  })  : entries = List.unmodifiable(entries),
        recurring = List.unmodifiable(recurring);

  static const currentSchema = 1;

  final int openingBalanceKurus;
  final List<MoneyEntry> entries;
  final List<RecurringItem> recurring;
  final AppTheme themeMode;

  AppData copyWith({
    int? openingBalanceKurus,
    List<MoneyEntry>? entries,
    List<RecurringItem>? recurring,
    AppTheme? themeMode,
  }) =>
      AppData(
        openingBalanceKurus: openingBalanceKurus ?? this.openingBalanceKurus,
        entries: entries ?? this.entries,
        recurring: recurring ?? this.recurring,
        themeMode: themeMode ?? this.themeMode,
      );

  Map<String, dynamic> toJson() => {
        'schemaVersion': currentSchema,
        'openingBalanceKurus': openingBalanceKurus,
        'themeMode': themeMode.name,
        'entries': [for (final e in entries) e.toJson()],
        'recurring': [for (final r in recurring) r.toJson()],
      };

  factory AppData.fromJson(Map<String, dynamic> j) {
    final version = j['schemaVersion'];
    if (version is! int || version < 1) throw const FormatException('Sürüm bilgisi yok');
    if (version > currentSchema) throw const FormatException('Daha yeni bir sürümün verisi');
    return AppData(
      openingBalanceKurus: j['openingBalanceKurus'] as int,
      themeMode: AppTheme.values.byName(j['themeMode'] as String),
      entries: [
        for (final e in j['entries'] as List) MoneyEntry.fromJson(e as Map<String, dynamic>),
      ],
      recurring: [
        for (final r in j['recurring'] as List) RecurringItem.fromJson(r as Map<String, dynamic>),
      ],
    );
  }
}
