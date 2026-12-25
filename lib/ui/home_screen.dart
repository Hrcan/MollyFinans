import 'package:material_ui/material_ui.dart';
import '../domain/models.dart';
import '../domain/money.dart';
import '../domain/schedule.dart';
import '../domain/summary.dart';
import '../state/app_controller.dart';
import 'categories.dart';
import 'format.dart';
import 'forms.dart';
import 'theme.dart';
import 'widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        if (box.maxWidth < 840) {
          return const PageBody(children: [_MonthPanel(), _YearSection(), _Upcoming(), _Recent()]);
        }
        return const PageBody(maxWidth: 1200, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Column(children: [_MonthPanel(), _YearSection()])),
            SizedBox(width: 32),
            Expanded(child: Column(children: [_Upcoming(), _Recent()])),
          ]),
        ]);
      });
}

/// Ayın hesabı kâğıttaki çıkarma işlemi gibi alt alta durur.
class _MonthPanel extends StatelessWidget {
  const _MonthPanel();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = MollyColors.of(context);
    final text = Theme.of(context).textTheme;
    final month = monthSummary(app.data, app.today.year, app.today.month);
    final row = text.titleMedium!.copyWith(color: c.panelMuted);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      decoration: BoxDecoration(color: c.panel, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${monthName(app.today.month)} ${app.today.year}',
            style: text.titleLarge?.copyWith(color: c.onPanel, fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        AmountRow(label: 'Gelir', amount: formatKurus(month.income, signed: true), style: row),
        AmountRow(label: 'Gider', amount: formatKurus(-month.expense), style: row),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: ColoredBox(color: c.coin, child: const SizedBox(height: 3, width: double.infinity)),
        ),
        Text(month.net < 0 ? 'Bu ay açık' : 'Bu ay kalan', style: row),
        Align(
          alignment: Alignment.centerRight,
          child: MoneyText(formatKurus(month.net),
              style: text.displaySmall?.copyWith(color: c.onPanel, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }
}

class _YearSection extends StatelessWidget {
  const _YearSection();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final year = yearSummary(app.data, app.today.year, app.today);
    final style = Theme.of(context).textTheme.bodyLarge;
    final balance = currentBalance(app.data, app.today);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionTitle('${app.today.year} yılı'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(children: [
          AmountRow(label: 'Yıllık harcama', amount: formatKurus(year.expense), style: style),
          AmountRow(
              label: 'Aylık ortalama harcama',
              amount: formatKurus(year.averageExpense),
              style: style),
          AmountRow(
              label: year.averageNet < 0 ? 'Aylık ortalama açık' : 'Aylık ortalama birikim',
              amount: formatKurus(year.averageNet, signed: true),
              style: style),
          AmountRow(
              label: 'Aboneliklerin yıllık maliyeti',
              amount: formatKurus(activeSubscriptionsYearly(app.data, app.today)),
              style: style),
          const Divider(height: 20),
          AmountRow(
              label: balance < 0 ? 'Güncel borç' : 'Güncel birikim',
              amount: formatKurus(balance),
              style: style?.copyWith(fontWeight: FontWeight.w700)),
        ]),
      ),
    ]);
  }
}

class _Upcoming extends StatelessWidget {
  const _Upcoming();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final list = upcomingPayments(app.data, app.today);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SectionTitle('Önümüzdeki 30 gün'),
      if (list.isEmpty)
        const EmptyHint('Bekleyen ödeme yok. Abonelikler sayfasından abonelik, kira veya maaş '
            'eklediğinde günü yaklaşanlar burada görünür.'),
      for (final p in list.take(8))
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          leading: Icon(categoryOf(p.item.categoryId).icon),
          title: Text(p.item.name, maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: Text(
              '${describeDue(p.due, app.today)}, ${formatKurus(p.item.kind == EntryKind.income ? p.amountKurus : -p.amountKurus, signed: true)}',
              style: p.due.isBefore(app.today)
                  ? TextStyle(color: MollyColors.of(context).expense, fontWeight: FontWeight.w600)
                  : null),
          trailing: OutlinedButton(
            // DEĞİŞİKLİK (2026-12-25): Önce aynı ödemenin elle girilip girilmediği soruluyor.
            // Neden: çift sayım. ESKİ: onPressed: () => runAction(context, app.markPaid(p.item, p.due),
            //     success: '${p.item.name} işlemlere eklendi'),
            onPressed: () => _markPaid(context, app, p),
            child: Text(p.item.kind == EntryKind.income ? 'Geldi' : 'Ödendi'),
          ),
        ),
      if (list.length > 8) EmptyHint('${list.length - 8} ödeme daha var.'),
    ]);
  }
}

Future<void> _markPaid(BuildContext context, AppController app, DuePayment p) async {
  final match = findMatchingEntry(app.data, p.item, p.due);
  final same = match == null ? false : await askSamePayment(context, match, p.item, p.due);
  if (same == null || !context.mounted) return;
  await runAction(
      context,
      match != null && same
          ? app.linkPayment(match.id, p.item, p.due)
          : app.markPaid(p.item, p.due),
      success: same ? '${p.item.name} var olan işleme bağlandı' : '${p.item.name} işlemlere eklendi');
}

class _Recent extends StatelessWidget {
  const _Recent();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    // DEĞİŞİKLİK (2026-12-25): İleri tarihli işlemler ayrı başlıkta. Neden: ocak maaşı listede
    // görünüyor ama aralık gelirine girmediği için kafa karıştırıyordu.
    // ESKİ: final list = [...app.data.entries]..sort((a, b) => b.date.compareTo(a.date));
    final list = app.data.entries.where((e) => !e.date.isAfter(app.today)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final future = app.data.entries.where((e) => e.date.isAfter(app.today)).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SectionTitle('Son işlemler'),
      if (list.isEmpty) const EmptyHint('Henüz işlem yok. Artı düğmesiyle ilk gelirini veya giderini ekle.'),
      for (final e in list.take(5))
        EntryTile(
            entry: e, subtitle: formatDate(e.date), onTap: () => openEntryForm(context, entry: e)),
      if (future.isNotEmpty) ...[
        const SectionTitle('İleri tarihli işlemler'),
        const EmptyHint('Bunlar günü geldiğinde toplamlara girer.'),
        for (final e in future.take(5))
          EntryTile(
              entry: e, subtitle: formatDate(e.date), onTap: () => openEntryForm(context, entry: e)),
      ],
    ]);
  }
}
