import 'package:material_ui/material_ui.dart';
import '../domain/models.dart';
import '../domain/money.dart';
import '../state/app_controller.dart';
import 'categories.dart';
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
  });
  final String title;
  final GlobalKey<FormState> formKey;
  final List<Widget> fields;
  final VoidCallback onSave;
  final bool saving;
  final VoidCallback? onDelete;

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
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    for (final f in fields)
                      Padding(padding: const EdgeInsets.only(bottom: 16), child: f),
                    FilledButton(
                      key: const Key('save'),
                      onPressed: saving ? null : onSave,
                      child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12), child: Text('Kaydet')),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}

class _AmountField extends StatelessWidget {
  const _AmountField(this.controller);
  final TextEditingController controller;
  @override
  Widget build(BuildContext context) => TextFormField(
        key: const Key('amount'),
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: Theme.of(context).textTheme.headlineSmall,
        decoration: const InputDecoration(labelText: 'Tutar', suffixText: '₺'),
        validator: validateAmount,
      );
}

class _CategoryField extends StatelessWidget {
  const _CategoryField({required this.kind, required this.value, required this.onChanged});
  final EntryKind kind;
  final String value;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
        key: ValueKey(kind),
        initialValue: value,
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

String _firstCategory(EntryKind kind) => categories.firstWhere((c) => c.kind == kind).id;

/// Kayıtlı kategori listede yoksa açılır listenin çökmesini önler.
String _validCategory(String id, EntryKind kind) =>
    categories.any((c) => c.id == id && c.kind == kind) ? id : _firstCategory(kind);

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
  late String _category;
  late DateTime _date;
  bool _ready = false, _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    _app = AppScope.of(context);
    final e = widget.entry;
    _kind = e?.kind ?? EntryKind.expense;
    _category = _validCategory(e?.categoryId ?? '', _kind);
    _date = e?.date ?? _app.today;
    _amount = TextEditingController(text: e == null ? '' : formatPlain(e.amountKurus));
    _note = TextEditingController(text: e?.note);
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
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

  void _save() {
    if (!_form.currentState!.validate()) return;
    final old = widget.entry;
    final e = MoneyEntry(
      id: old?.id ?? _app.newId(),
      kind: _kind,
      amountKurus: parseKurus(_amount.text)!,
      date: _date,
      categoryId: _category,
      note: _note.text.trim(),
      recurringId: old?.recurringId,
      dueDate: old?.dueDate,
    );
    _finish(old == null ? _app.addEntry(e) : _app.updateEntry(e));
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
        onSave: _save,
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
              _category = _firstCategory(_kind);
            }),
          ),
          _AmountField(_amount),
          _CategoryField(
              kind: _kind, value: _category, onChanged: (v) => setState(() => _category = v)),
          _DateField(label: 'Tarih', value: _date, onChanged: (d) => setState(() => _date = d)),
          TextFormField(
              controller: _note,
              maxLength: 80,
              decoration: const InputDecoration(labelText: 'Not (isteğe bağlı)')),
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
  late String _category;
  late DateTime _date;
  late int _oldAmount;
  bool _fromToday = true, _ready = false, _saving = false;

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
    _category = _validCategory(i?.categoryId ?? 'eglence', _type.kind);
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

  void _save() {
    if (!_form.currentState!.validate()) return;
    _finish(_app.saveRecurring(RecurringItem(
      id: widget.item?.id ?? _app.newId(),
      name: _name.text.trim(),
      kind: _type.kind,
      isSubscription: _type == _RecurringType.subscription,
      frequency: _frequency,
      firstDate: _date,
      prices: _prices(parseKurus(_amount.text)!),
      categoryId: _category,
      status: widget.item?.status ?? RecurringStatus.active,
    )));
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
        onSave: _save,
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
              if (t!.kind != _type.kind) _category = _firstCategory(t.kind);
              _type = t;
            }),
          ),
          TextFormField(
            key: const Key('name'),
            controller: _name,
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
              label: widget.item == null ? 'Sıradaki ödeme tarihi' : 'İlk ödeme tarihi',
              value: _date,
              onChanged: (d) => setState(() => _date = d)),
          _CategoryField(
              kind: _type.kind, value: _category, onChanged: (v) => setState(() => _category = v)),
        ],
      );
}
