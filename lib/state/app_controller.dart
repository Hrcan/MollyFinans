import 'package:flutter/foundation.dart';
import '../data/app_store.dart';
import '../domain/models.dart';

/// Ekranların okuduğu durum. Değişiklikler sırayla uygulanır ve ancak diske
/// yazılabildiyse görünür olur; ekrandaki veri her zaman kayıtlı veridir.
class AppController extends ChangeNotifier {
  AppController(this._store, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  final AppStore _store;
  final DateTime Function() _now;

  AppData _data = AppData();
  bool _loaded = false;
  bool _loadFailed = false;
  bool _saveFailed = false;
  Future<void> _queue = Future.value();
  int _idCounter = 0;

  AppData get data => _data;
  bool get loaded => _loaded;
  bool get loadFailed => _loadFailed;
  bool get saveFailed => _saveFailed;
  DateTime get today => dateOnly(_now());

  String newId() => '${DateTime.now().microsecondsSinceEpoch}-${_idCounter++}';

  Future<void> load() async {
    try {
      _data = await _store.load();
      _loaded = true;
      _loadFailed = false;
    } catch (_) {
      _loadFailed = true;
    }
    notifyListeners();
  }

  /// Başarılıysa true döner. [force] yalnızca geri yüklemede kullanılır.
  Future<bool> _update(AppData? Function(AppData) change, {bool force = false}) {
    final result = _queue.then((_) async {
      if (!_loaded && !force) return false;
      final next = change(_data);
      if (next == null) return true;
      try {
        await _store.save(next);
        _data = next;
        _loaded = true;
        _loadFailed = false;
        _saveFailed = false;
        return true;
      } catch (_) {
        _saveFailed = true;
        return false;
      } finally {
        notifyListeners();
      }
    });
    _queue = result;
    return result;
  }

  Future<bool> addEntry(MoneyEntry e) => _update((d) => d.copyWith(entries: [...d.entries, e]));

  Future<bool> updateEntry(MoneyEntry e) =>
      _update((d) => d.copyWith(entries: [for (final x in d.entries) x.id == e.id ? e : x]));

  Future<bool> deleteEntry(String id) =>
      _update((d) => d.copyWith(entries: d.entries.where((e) => e.id != id).toList()));

  // DEĞİŞİKLİK (2026-12-25): Kayıt sırasında var olan işlemler ödemelere bağlanabiliyor.
  // Neden: çift sayımı önlemek. ESKİ: saveRecurring(RecurringItem item) yalnızca kaydı yazıyordu.
  /// Yeni düzenli kaydı ekler veya aynı kimlikli kaydı günceller.
  /// [links]: işlem kimliği ve o işlemin karşıladığı vade.
  Future<bool> saveRecurring(RecurringItem item, {Map<String, DateTime> links = const {}}) =>
      _update((d) => d.copyWith(
            recurring: [
              for (final r in d.recurring)
                if (r.id != item.id) r,
              item,
            ],
            entries: [
              for (final e in d.entries)
                links.containsKey(e.id) ? _linked(e, item, links[e.id]!) : e,
            ],
          ));

  MoneyEntry _linked(MoneyEntry e, RecurringItem item, DateTime due) => MoneyEntry(
        id: e.id,
        kind: e.kind,
        amountKurus: e.amountKurus,
        date: e.date,
        categoryId: e.categoryId,
        note: e.note,
        recurringId: item.id,
        dueDate: due,
      );

  /// Var olan işlemi [due] ödemesi sayar; yeni işlem oluşturmaz.
  Future<bool> linkPayment(String entryId, RecurringItem item, DateTime due) => _update((d) {
        if (d.entries.any((e) => e.recurringId == item.id && e.dueDate == due)) return null;
        return d.copyWith(
            entries: [for (final e in d.entries) e.id == entryId ? _linked(e, item, due) : e]);
      });

  Future<bool> deleteRecurring(String id) =>
      _update((d) => d.copyWith(recurring: d.recurring.where((r) => r.id != id).toList()));

  Future<bool> _changeRecurring(String id, RecurringItem Function(RecurringItem) f) =>
      _update((d) => d.copyWith(recurring: [for (final r in d.recurring) r.id == id ? f(r) : r]));

  Future<bool> setStatus(String id, RecurringStatus status) =>
      _changeRecurring(id, (r) => r.copyWith(status: status));

  /// Yeni fiyat bugünden geçerli olur; geçmişteki fiyat korunur.
  Future<bool> changePrice(String id, int amountKurus) => _changeRecurring(
      id,
      (r) => RecurringItem(
            id: r.id,
            name: r.name,
            kind: r.kind,
            isSubscription: r.isSubscription,
            frequency: r.frequency,
            firstDate: r.firstDate,
            prices: [
              for (final p in r.prices)
                if (p.from != today) p,
              PriceChange(from: today, amountKurus: amountKurus),
            ],
            categoryId: r.categoryId,
            status: r.status,
            trackedFrom: r.trackedFrom,
          ));

  Future<bool> markPaid(RecurringItem item, DateTime due) => _update((d) {
        if (d.entries.any((e) => e.recurringId == item.id && e.dueDate == due)) return null;
        return d.copyWith(entries: [
          ...d.entries,
          MoneyEntry(
            id: newId(),
            kind: item.kind,
            amountKurus: item.priceOn(due),
            // İleri tarihli vade erken ödendiyse para bugün çıkmıştır.
            date: due.isAfter(today) ? today : due,
            categoryId: item.categoryId,
            note: item.name,
            recurringId: item.id,
            dueDate: due,
          ),
        ]);
      });

  Future<bool> setOpeningBalance(int kurus) =>
      _update((d) => d.copyWith(openingBalanceKurus: kurus));

  Future<bool> setThemeMode(AppTheme mode) => _update((d) => d.copyWith(themeMode: mode));

  Future<bool> restore(AppData data) => _update((_) => data, force: true);
}
