import 'package:material_ui/material_ui.dart';
import '../domain/money.dart';
import '../domain/summary.dart';
import 'categories.dart';
import 'format.dart';
import 'forms.dart';
import 'widgets.dart';

/// Türkçe büyük/küçük harfe duyarsız arama için (İ/ı ayrımı).
String foldTurkish(String s) =>
    s.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase().replaceAll('ı', 'i');

class EntriesScreen extends StatefulWidget {
  const EntriesScreen({super.key});
  @override
  State<EntriesScreen> createState() => _EntriesScreenState();
}

class _EntriesScreenState extends State<EntriesScreen> {
  DateTime? _month;
  String _query = '';
  String? _category;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final month = _month ?? DateTime(app.today.year, app.today.month);
    final searching = _query.trim().isNotEmpty;
    final query = foldTurkish(_query.trim());
    // Arama bütün aylarda, liste seçili ayda çalışır.
    final list = app.data.entries.where((e) {
      if (_category != null && e.categoryId != _category) return false;
      if (searching) {
        return foldTurkish('${e.note} ${categoryOf(e.categoryId).name}').contains(query);
      }
      return e.date.year == month.year && e.date.month == month.month;
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final sum = monthSummary(app.data, month.year, month.month);

    return PageBody(children: [
      const PageTitle('İşlemler'),
      TextField(
        decoration: const InputDecoration(
            labelText: 'Bütün işlemlerde ara', prefixIcon: Icon(Icons.search)),
        onChanged: (v) => setState(() => _query = v),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String?>(
        initialValue: _category,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Kategori'),
        items: [
          const DropdownMenuItem(value: null, child: Text('Hepsi')),
          for (final c in categories) DropdownMenuItem(value: c.id, child: Text(c.name)),
        ],
        onChanged: (v) => setState(() => _category = v),
      ),
      if (!searching) ...[
        const SizedBox(height: 12),
        Row(children: [
          IconButton(
              tooltip: 'Önceki ay',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => setState(() => _month = DateTime(month.year, month.month - 1))),
          Expanded(
              child: Text('${monthName(month.month)} ${month.year}',
                  textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium)),
          IconButton(
              tooltip: 'Sonraki ay',
              icon: const Icon(Icons.chevron_right),
              onPressed: () => setState(() => _month = DateTime(month.year, month.month + 1))),
        ]),
        if (_category == null) ...[
          AmountRow(label: 'Ayın geliri', amount: formatKurus(sum.income, signed: true)),
          AmountRow(label: 'Ayın gideri', amount: formatKurus(-sum.expense)),
        ],
      ],
      const SizedBox(height: 8),
      if (list.isEmpty)
        EmptyHint(searching || _category != null
            ? 'Eşleşen işlem yok. Aramayı veya kategoriyi değiştir.'
            : 'Bu ayda işlem yok. Artı düğmesiyle ekleyebilirsin.'),
      for (final (i, e) in list.indexed) ...[
        if (i == 0 || list[i - 1].date != e.date) SectionTitle(formatDate(e.date)),
        EntryTile(entry: e, onTap: () => openEntryForm(context, entry: e)),
      ],
    ]);
  }
}

