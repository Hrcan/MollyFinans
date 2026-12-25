import 'package:material_ui/material_ui.dart';
import '../domain/models.dart';
import '../domain/money.dart';
import '../domain/schedule.dart';
import '../domain/summary.dart';
import 'categories.dart';
import 'format.dart';
import 'forms.dart';
import 'theme.dart';
import 'widgets.dart';

class SubscriptionsScreen extends StatelessWidget {
  const SubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final c = MollyColors.of(context);
    final text = Theme.of(context).textTheme;
    int cost(RecurringItem r) => yearlyCostKurus(r, app.today);
    final all = [...app.data.recurring]..sort((a, b) => cost(b).compareTo(cost(a)));
    bool active(RecurringItem r) => r.status == RecurringStatus.active;
    final subs = all.where((r) => r.isSubscription && active(r)).toList();
    final others = all.where((r) => !r.isSubscription && active(r)).toList();
    final stopped = all.where((r) => !active(r)).toList();
    final yearly = activeSubscriptionsYearly(app.data, app.today);
    final most = subs.isEmpty ? 0 : cost(subs.first);

    return PageBody(children: [
      const PageTitle('Abonelikler'),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: c.panel, borderRadius: BorderRadius.circular(20)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Bir yılda aboneliklere giden',
              style: text.titleMedium?.copyWith(color: c.panelMuted)),
          const SizedBox(height: 4),
          MoneyText(formatKurus(yearly),
              style: text.displaySmall?.copyWith(color: c.onPanel, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('Ayda ortalama ${formatKurus((yearly / 12).round())}',
              style: text.bodyLarge?.copyWith(color: c.panelMuted)),
        ]),
      ),
      if (subs.isEmpty)
        const Padding(
          padding: EdgeInsets.only(top: 16),
          child: EmptyHint('Etkin abonelik yok. Artı düğmesiyle ekle; yılda ne kadar tuttuğunu burada gör.'),
        ),
      const SizedBox(height: 12),
      for (final r in subs) _RecurringTile(item: r, share: cost(r) / most),
      if (others.isNotEmpty) const SectionTitle('Diğer düzenli kayıtlar'),
      for (final r in others) _RecurringTile(item: r),
      if (stopped.isNotEmpty) const SectionTitle('Duraklatılan ve iptal edilenler'),
      for (final r in stopped) _RecurringTile(item: r),
    ]);
  }
}

class _RecurringTile extends StatelessWidget {
  const _RecurringTile({required this.item, this.share});
  final RecurringItem item;

  /// En pahalı aboneliğe göre uzunluk; yalnızca aboneliklerde çizilir.
  final double? share;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(color: scheme.onSurfaceVariant);
    final yearly = yearlyCostKurus(item, app.today);
    final status = switch (item.status) {
      RecurringStatus.active =>
        'Sıradaki: ${formatDate(nextDue(item, app.today))}',
      RecurringStatus.paused => 'Duraklatıldı',
      RecurringStatus.cancelled => item.kind == EntryKind.expense
          ? 'İptal edildi, yılda ${formatKurus(yearly)} cebinde kalıyor'
          : 'Sona erdi',
    };
    Future<void> set(RecurringStatus s, String message) =>
        runAction(context, app.setStatus(item.id, s), success: message);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => openRecurringForm(context, item: item),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 10, 0, 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
              padding: const EdgeInsets.only(top: 2, right: 16),
              child: Icon(categoryOf(item.categoryId).icon, color: scheme.onSurfaceVariant)),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                    child: Text(item.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
                const SizedBox(width: 8),
                // DEĞİŞİKLİK (2026-12-25): Tutar sağa yaslandı. Neden: tutarlar alt alta hizasızdı.
                // ESKİ: Flexible(child: MoneyText(formatKurus(yearly), style: ...)),
                Flexible(
                    child: Align(
                        alignment: Alignment.centerRight,
                        child: MoneyText(formatKurus(yearly),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)))),
              ]),
              if (share != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: share!.clamp(0.01, 1.0),
                    child: Container(
                      height: 6,
                      decoration: BoxDecoration(
                          color: scheme.primary,
                          borderRadius: const BorderRadius.horizontal(right: Radius.circular(4))),
                    ),
                  ),
                ),
              Text('${item.frequency.label} ${formatKurus(item.priceOn(app.today))}', style: muted),
              Text(status, style: muted),
            ]),
          ),
          PopupMenuButton<RecurringStatus>(
            tooltip: '${item.name} seçenekleri',
            onSelected: (s) => set(
                s,
                switch (s) {
                  RecurringStatus.active => '${item.name} yeniden etkin',
                  RecurringStatus.paused => '${item.name} duraklatıldı',
                  RecurringStatus.cancelled => '${item.name} iptal edildi olarak işaretlendi',
                }),
            itemBuilder: (_) => [
              if (item.status != RecurringStatus.active)
                const PopupMenuItem(value: RecurringStatus.active, child: Text('Yeniden başlat')),
              if (item.status == RecurringStatus.active)
                const PopupMenuItem(value: RecurringStatus.paused, child: Text('Duraklat')),
              if (item.status != RecurringStatus.cancelled)
                const PopupMenuItem(
                    value: RecurringStatus.cancelled, child: Text('İptal edildi olarak işaretle')),
            ],
          ),
        ]),
      ),
    );
  }
}
