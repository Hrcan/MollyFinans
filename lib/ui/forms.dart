import 'package:material_ui/material_ui.dart';
import '../domain/models.dart';
import '../domain/money.dart';
import '../state/app_controller.dart';
import '../domain/schedule.dart';
import 'amount_formatter.dart';
import 'categories.dart';
import 'category_guess.dart';
import 'format.dart';
import 'widgets.dart';

Future<void> openEntryForm(BuildContext context, {MoneyEntry? entry}) => Navigator.push(
    context,
    MaterialPageRoute<void>(
        fullscreenDialog: true, builder: (_) => EntryForm(entry: entry)));

Future<void> openRecurringForm(BuildContext context, {RecurringItem? item}) => Navigator.push(
    context,
    MaterialPageRoute<void>(
        fullscreenDialog: true, builder: (_) => RecurringForm(item: item)));

String? validateAmount(String? v) =>
    parseKurus(v ?? '') == null ? 'Geçerli bir tutar yaz, örneğin 1.250,50' : null;

/// İki formun ortak çerçevesi.
class _FormPage extends StatelessWidget {
  const _FormPage({
    required this.title,
    required this.formKey,
    required this.fields,
    required this.onSave,
    required this.saving,
    this.onDelete,
    this.onSaveAndNew,
    this.notice,
  });
  final String title;
  final GlobalKey<FormState> formKey;
  final List<Widget> fields;
  final VoidCallback onSave;
  final bool saving;
  final VoidCallback? onDelete;
  final VoidCallback? onSaveAndNew;

  /// Düğmelerin üstünde duran sonuç veya uyarı metni.
  final String? notice;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          leading: IconButton(
              key: const Key('close'),
              tooltip: 'Kapat',
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context)),
          title: Text(title),
          actions: [
            if (onDelete != null)
              IconButton(
                  tooltip: 'Sil', icon: const Icon(Icons.delete_outline), onPressed: onDelete),
          ],
        ),
        // DEĞİŞİKLİK (2026-12-25): Kaydet düğmesi kaydırılan alanın dışına, alta sabitlendi ve
        // "Kaydet ve yeni ekle" eklendi. Neden: klavye düğmeyi kapatıyordu, art arda kayıt zordu.
        // ESKİ: FilledButton(key: Key('save')) SingleChildScrollView içindeki son öğeydi.
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(children: [
                Expanded(
                  child: Form(
                    key: formKey,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        for (final f in fields)
                          Padding(padding: const EdgeInsets.only(bottom: 16), child: f),
                      ]),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if (notice != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Semantics(liveRegion: true, child: Text(notice!)),
                      ),
                    Row(children: [
                      if (onSaveAndNew != null) ...[
                        Expanded(
                          child: OutlinedButton(
                            key: const Key('saveAndNew'),
                            onPressed: saving ? null : onSaveAndNew,
                            child: const Text('Kaydet ve yeni ekle', textAlign: TextAlign.center),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: FilledButton(
                          key: const Key('save'),
                          onPressed: saving ? null : onSave,
                          child: const Text('Kaydet'),
                        ),
                      ),
                    ]),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      );
}

class _AmountField extends StatefulWidget {
  const _AmountField(this.controller, {this.focusNode});
  final TextEditingController controller;
  final FocusNode? focusNode;
  @override
  State<_AmountField> createState() => _AmountFieldState();
}

class _AmountFieldState extends State<_AmountField> {
  final _formatter = AmountFormatter();
  @override
  Widget build(BuildContext context) => TextFormField(
        key: const Key('amount'),
        controller: widget.controller,
        focusNode: widget.focusNode,
        inputFormatters: [_formatter],
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: Theme.of(context).textTheme.headlineSmall,
        decoration: const InputDecoration(labelText: 'Tutar', suffixText: '₺'),
        validator: validateAmount,
      );
}

class _CategoryField extends StatelessWidget {
  const _CategoryField({required this.kind, required this.value, required this.onChanged});
  final EntryKind kind;

  // DEĞİŞİKLİK (2026-12-25): Kategori boş başlıyor, addan tahmin ediliyor ve seçilmesi zorunlu.
  // Neden: hazır gelen "Market" değişmediği için faturalar markete yazılıyordu.
  // ESKİ: final String value; key: ValueKey(kind), doğrulama yoktu.
  final String? value;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
        key: ValueKey((kind, value)),
        initialValue: value,
        validator: (v) => v == null ? 'Bir kategori seç' : null,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Kategori'),
        items: [
          for (final c in categories.where((c) => c.kind == kind))
            DropdownMenuItem(value: c.id, child: Text(c.name)),
        ],
        onChanged: (v) => onChanged(v!),
      );
}

class _DateField extends StatelessWidget {
  const _DateField({required this.label, required this.value, required this.onChanged});
  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () async {
          final picked = await showDatePicker(
              context: context,
              initialDate: value,
              firstDate: DateTime(2000),
              lastDate: DateTime(2100, 12, 31));
          if (picked != null) onChanged(dateOnly(picked));
        },
        child: InputDecorator(
          decoration: InputDecoration(
              labelText: label, suffixIcon: const Icon(Icons.calendar_today_outlined)),
          child: Text(formatDate(value)),
        ),
      );
}

// ESKİ (2026-12-25): _firstCategory(kind) listedeki ilk kategoriyi hazır seçiyordu.
/// Kayıtlı kategori listede yoksa açılır listenin çökmesini önler.
String? _validCategory(String? id, EntryKind kind) =>
    categories.any((c) => c.id == id && c.kind == kind) ? id : null;

const _missingFields = 'Eksik veya hatalı alanları düzelt.';

class EntryForm extends StatefulWidget {
  const EntryForm({super.key, this.entry});
  final MoneyEntry? entry;
  @override
  State<EntryForm> createState() => _EntryFormState();
}

class _EntryFormState extends State<EntryForm> {
  final _form = GlobalKey<FormState>();
  late final AppController _app;
  late final TextEditingController _amount, _note;
  late EntryKind _kind;
  String? _category;
  late DateTime _date;
  final _amountFocus = FocusNode();
  String? _notice;
  bool _ready = false, _saving = false, _categoryChosen = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    _app = AppScope.of(context);
    final e = widget.entry;
    _kind = e?.kind ?? EntryKind.expense;
    _category = _validCategory(e?.categoryId, _kind);
    _categoryChosen = _category != null;
    _date = e?.date ?? _app.today;
    _amount = TextEditingController(text: e == null ? '' : formatPlain(e.amountKurus));
    _note = TextEditingController(text: e?.note);
  }

  /// Kullanıcı kendisi seçmediyse kategoriyi nottan tahmin eder.
  void _guess() {
    if (!_categoryChosen) setState(() => _category = guessCategory(_note.text, _kind));
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  Future<void> _finish(Future<bool> action) async {
    setState(() => _saving = true);
    final ok = await runAction(context, action);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => _saving = false);
    }
  }

  // DEĞİŞİKLİK (2026-12-25): Düzenli bir ödemeyle eşleşen işlem soruluyor; [another] ise form
  // açık kalıyor. Neden: çift sayım ve art arda kayıt. ESKİ: void _save() doğrudan kaydediyordu.
  Future<void> _save({bool another = false}) async {
    if (!_form.currentState!.validate()) {
      setState(() => _notice = _missingFields);
      return;
    }
    final old = widget.entry;
    var e = MoneyEntry(
      id: old?.id ?? _app.newId(),
      kind: _kind,
      amountKurus: parseKurus(_amount.text)!,
      date: _date,
      categoryId: _category!,
      note: _note.text.trim(),
      recurringId: old?.recurringId,
      dueDate: old?.dueDate,
    );
    final match = old == null ? findMatchingDue(_app.data, e, _app.today) : null;
    if (match != null) {
      final same = await askSamePayment(context, e, match.item, match.due);
      if (same == null || !mounted) return;
      if (same) {
        e = MoneyEntry(
          id: e.id,
          kind: e.kind,
          amountKurus: e.amountKurus,
          date: e.date,
          categoryId: e.categoryId,
          note: e.note,
          recurringId: match.item.id,
          dueDate: match.due,
        );
      }
    }
    if (!another) return _finish(old == null ? _app.addEntry(e) : _app.updateEntry(e));
    setState(() => _saving = true);
    final ok = await runAction(context, _app.addEntry(e));
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (!ok) return;
      _notice = 'Eklendi: ${e.note.isEmpty ? categoryOf(e.categoryId).name : e.note}, '
          '${formatKurus(e.amountKurus)}';
      _amount.clear();
      _note.clear();
      _category = null;
      _categoryChosen = false;
    });
    if (ok) _amountFocus.requestFocus();
  }

  Future<void> _delete() async {
    if (await confirm(context,
            title: 'İşlem silinsin mi?', body: 'Bu işlem geri alınamaz.', action: 'Sil') &&
        mounted) {
      await _finish(_app.deleteEntry(widget.entry!.id));
    }
  }

  @override
  Widget build(BuildContext context) => _FormPage(
        title: widget.entry == null ? 'İşlem ekle' : 'İşlemi düzenle',
        formKey: _form,
        saving: _saving,
        notice: _notice,
        onSave: _save,
        onSaveAndNew: widget.entry == null ? () => _save(another: true) : null,
        onDelete: widget.entry == null ? null : _delete,
        fields: [
          SegmentedButton<EntryKind>(
            segments: const [
              ButtonSegment(value: EntryKind.expense, label: Text('Gider'), icon: Icon(Icons.remove)),
              ButtonSegment(value: EntryKind.income, label: Text('Gelir'), icon: Icon(Icons.add)),
            ],
            selected: {_kind},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() {
              _kind = s.first;
              _categoryChosen = false;
              _category = guessCategory(_note.text, _kind);
            }),
          ),
          _AmountField(_amount, focusNode: _amountFocus),
          // Not, kategori tahmin edilebilsin diye kategoriden önce gelir.
          TextFormField(
              key: const Key('note'),
              controller: _note,
              maxLength: 80,
              onChanged: (_) => _guess(),
              decoration: const InputDecoration(
                  labelText: 'Not (isteğe bağlı)', hintText: 'Örneğin elektrik')),
          _CategoryField(
              kind: _kind,
              value: _category,
              onChanged: (v) => setState(() {
                    _category = v;
                    _categoryChosen = true;
                  })),
          _DateField(label: 'Tarih', value: _date, onChanged: (d) => setState(() => _date = d)),
        ],
      );
}

enum _RecurringType {
  subscription('Abonelik'),
  expense('Düzenli gider'),
  income('Düzenli gelir');

  const _RecurringType(this.label);
  final String label;
  EntryKind get kind => this == income ? EntryKind.income : EntryKind.expense;
}

class RecurringForm extends StatefulWidget {
  const RecurringForm({super.key, this.item});
  final RecurringItem? item;
  @override
  State<RecurringForm> createState() => _RecurringFormState();
}

class _RecurringFormState extends State<RecurringForm> {
  final _form = GlobalKey<FormState>();
  late final AppController _app;
  late final TextEditingController _name, _amount;
  late _RecurringType _type;
  late Frequency _frequency;
  String? _category;
  late DateTime _date;
  late int _oldAmount;
  final _nameFocus = FocusNode();
  String? _notice;
  bool _fromToday = true, _ready = false, _saving = false, _categoryChosen = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    _app = AppScope.of(context);
    final i = widget.item;
    _type = i == null || i.isSubscription
        ? _RecurringType.subscription
        : (i.kind == EntryKind.income ? _RecurringType.income : _RecurringType.expense);
    _frequency = i?.frequency ?? Frequency.monthly;
    _category = _validCategory(i?.categoryId, _type.kind);
    _categoryChosen = _category != null;
    _date = i?.firstDate ?? _app.today;
    _oldAmount = i?.priceOn(_app.today) ?? 0;
    _name = TextEditingController(text: i?.name);
    _amount = TextEditingController(text: i == null ? '' : formatPlain(_oldAmount))
      ..addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  bool get _priceChanged {
    final value = parseKurus(_amount.text);
    return widget.item != null && value != null && value != _oldAmount;
  }

  List<PriceChange> _prices(int amount) {
    final old = widget.item;
    if (old == null) return [PriceChange(from: _date, amountKurus: amount)];
    if (!_priceChanged) return old.prices;
    if (_fromToday) {
      return [
        for (final p in old.prices)
          if (p.from != _app.today) p,
        PriceChange(from: _app.today, amountKurus: amount),
      ];
    }
    // Yanlış yazılmış tutar düzeltiliyor: bugün geçerli olan fiyat değişir.
    final current =
        old.prices.lastWhere((p) => !p.from.isAfter(_app.today), orElse: () => old.prices.first);
    return [
      for (final p in old.prices)
        identical(p, current) ? PriceChange(from: p.from, amountKurus: amount) : p,
    ];
  }

  Future<void> _finish(Future<bool> action) async {
    setState(() => _saving = true);
    final ok = await runAction(context, action);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => _saving = false);
    }
  }

  void _guess() {
    if (!_categoryChosen) setState(() => _category = guessCategory(_name.text, _type.kind));
  }

  // DEĞİŞİKLİK (2026-12-25): Kaydetmeden önce eş işlemler ve geçmiş vadeler soruluyor.
  // Neden: çift sayım ve yeni aboneliğin "gecikti" görünmesi.
  // ESKİ: void _save() doğrudan _finish(_app.saveRecurring(...)) çağırıyordu.
  Future<void> _save({bool another = false}) async {
    if (!_form.currentState!.validate()) {
      setState(() => _notice = _missingFields);
      return;
    }
    var item = RecurringItem(
      id: widget.item?.id ?? _app.newId(),
      name: _name.text.trim(),
      kind: _type.kind,
      isSubscription: _type == _RecurringType.subscription,
      frequency: _frequency,
      firstDate: _date,
      prices: _prices(parseKurus(_amount.text)!),
      categoryId: _category!,
      status: widget.item?.status ?? RecurringStatus.active,
      trackedFrom: widget.item?.trackedFrom,
    );

    final links = <String, DateTime>{};
    final overdue = <DateTime>[];
    final own = AppData(entries: _app.data.entries, recurring: [item]);
    for (final p in upcomingPayments(own, _app.today)) {
      final rest = AppData(
          entries: _app.data.entries.where((e) => !links.containsKey(e.id)).toList());
      final match = findMatchingEntry(rest, item, p.due);
      if (match != null) {
        final same = await askSamePayment(context, match, item, p.due);
        if (same == null || !mounted) return;
        if (same) {
          links[match.id] = p.due;
          continue;
        }
      }
      if (p.due.isBefore(_app.today)) overdue.add(p.due);
    }
    if (overdue.isNotEmpty) {
      final income = item.kind == EntryKind.income;
      final paid = await askYesNo(context,
          title: '${formatDate(overdue.last)} ödemesi ${income ? 'geldi' : 'yapıldı'} mı?',
          body: 'Evet dersen takip ${formatDate(nextDue(item, _app.today))} tarihinden başlar; '
              'geçmiş ödeme işlemlere eklenmez. Hayır dersen gecikmiş olarak görünür.',
          yes: income ? 'Evet, geldi' : 'Evet, ödendi',
          no: 'Hayır');
      if (paid == null || !mounted) return;
      if (paid) item = item.copyWith(trackedFrom: _app.today);
    }

    final action = _app.saveRecurring(item, links: links);
    if (!another) return _finish(action);
    setState(() => _saving = true);
    final ok = await runAction(context, action);
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (!ok) return;
      _notice = 'Eklendi: ${item.name}, ${formatKurus(item.priceOn(_app.today))}';
      _name.clear();
      _amount.clear();
      _category = null;
      _categoryChosen = false;
    });
    if (ok) _nameFocus.requestFocus();
  }

  Future<void> _delete() async {
    if (await confirm(context,
            title: '"${widget.item!.name}" silinsin mi?',
            body: 'Kayıt listeden kalkar. Daha önce ödendi dediğin işlemler durur. '
                'Aboneliği bıraktıysan silmek yerine iptal edildi olarak işaretleyebilirsin.',
            action: 'Sil') &&
        mounted) {
      await _finish(_app.deleteRecurring(widget.item!.id));
    }
  }

  @override
  Widget build(BuildContext context) => _FormPage(
        title: widget.item == null ? 'Düzenli kayıt ekle' : 'Düzenli kaydı düzenle',
        formKey: _form,
        saving: _saving,
        notice: _notice,
        onSave: _save,
        onSaveAndNew: widget.item == null ? () => _save(another: true) : null,
        onDelete: widget.item == null ? null : _delete,
        fields: [
          DropdownButtonFormField<_RecurringType>(
            initialValue: _type,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Tür'),
            items: [
              for (final t in _RecurringType.values)
                DropdownMenuItem(value: t, child: Text(t.label)),
            ],
            onChanged: (t) => setState(() {
              if (t!.kind != _type.kind) {
                _categoryChosen = false;
                _category = guessCategory(_name.text, t.kind);
              }
              _type = t;
            }),
          ),
          TextFormField(
            key: const Key('name'),
            controller: _name,
            focusNode: _nameFocus,
            onChanged: (_) => _guess(),
            maxLength: 40,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Ad', hintText: 'Örneğin Netflix, kira, maaş'),
            validator: (v) => (v ?? '').trim().isEmpty ? 'Bir ad yaz' : null,
          ),
          _AmountField(_amount),
          if (_priceChanged)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Yeni tutar bugünden geçerli'),
              subtitle: const Text('Yanlış yazdığın tutarı düzeltiyorsan kapat.'),
              value: _fromToday,
              onChanged: (v) => setState(() => _fromToday = v),
            ),
          DropdownButtonFormField<Frequency>(
            initialValue: _frequency,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Ne sıklıkta'),
            items: [
              for (final f in Frequency.values) DropdownMenuItem(value: f, child: Text(f.label)),
            ],
            onChanged: (f) => setState(() => _frequency = f!),
          ),
          _DateField(
              // ESKİ (2026-12-25): 'Sıradaki ödeme tarihi'. Neden: geçmiş gün seçilmesi de doğal.
              label: widget.item == null ? 'Son veya sıradaki ödeme tarihi' : 'İlk ödeme tarihi',
              value: _date,
              onChanged: (d) => setState(() => _date = d)),
          _CategoryField(
              kind: _type.kind,
              value: _category,
              onChanged: (v) => setState(() {
                    _category = v;
                    _categoryChosen = true;
                  })),
        ],
      );
}
