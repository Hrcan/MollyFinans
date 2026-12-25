import 'package:material_ui/material_ui.dart';
import '../domain/models.dart';
import '../domain/money.dart';
import '../state/app_controller.dart';
import 'categories.dart';
import 'format.dart';
import 'theme.dart';

/// Denetleyiciyi alt ekranlara taşır; veri değişince ekranlar yenilenir.
class AppScope extends InheritedNotifier<AppController> {
  const AppScope({super.key, required AppController controller, required super.child})
      : super(notifier: controller);

  static AppController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

/// Tablette satırların aşırı uzamasını önleyen, kaydırılabilir sayfa.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.maxWidth = 760});
  final List<Widget> children;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: ListView(
              // DEĞİŞİKLİK (2026-12-25): Ekleme düğmesi artık listenin dışında.
              // ESKİ: padding: const EdgeInsets.fromLTRB(16, 20, 16, 104),
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
              children: children,
            ),
          ),
        ),
      );
}

class PageTitle extends StatelessWidget {
  const PageTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Text(text,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
        child: Text(text,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      );
}

/// Dar alanda taşmak yerine küçülen tutar metni.
class MoneyText extends StatelessWidget {
  const MoneyText(this.text, {super.key, this.style});
  final String text;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: Text(text, maxLines: 1, style: (style ?? const TextStyle()).figures),
      );
}

/// Solda açıklama, sağda tutar bulunan satır.
class AmountRow extends StatelessWidget {
  const AmountRow({super.key, required this.label, required this.amount, this.style});
  final String label;
  final String amount;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: 12),
          // DEĞİŞİKLİK (2026-12-25): Tutar sağa yaslandı. Neden: tutarlar alt alta hizasızdı.
          // ESKİ: Flexible(child: MoneyText(amount, style: style)),
          Flexible(
              child: Align(
                  alignment: Alignment.centerRight, child: MoneyText(amount, style: style))),
        ]),
      );
}

class EntryTile extends StatelessWidget {
  const EntryTile({super.key, required this.entry, this.onTap, this.subtitle});
  final MoneyEntry entry;
  final VoidCallback? onTap;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final category = categoryOf(entry.categoryId);
    final colors = MollyColors.of(context);
    final income = entry.kind == EntryKind.income;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Icon(category.icon),
      title: Text(entry.note.isEmpty ? category.name : entry.note,
          maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(subtitle ?? category.name),
      trailing: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 150),
        child: MoneyText(
          formatKurus(income ? entry.amountKurus : -entry.amountKurus, signed: true),
          style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: income ? colors.income : colors.expense),
        ),
      ),
      onTap: onTap,
    );
  }
}

class EmptyHint extends StatelessWidget {
  const EmptyHint(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Text(text,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, height: 1.4)),
      );
}

void showMessage(BuildContext context, String text, {SnackBarAction? action}) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), action: action, persist: false));

const saveError = 'Kaydedilemedi. Cihazda boş yer olduğunu kontrol edip yeniden dene.';

/// İşlemi çalıştırır, sonucunu kullanıcıya bildirir.
Future<bool> runAction(BuildContext context, Future<bool> action, {String? success}) async {
  final ok = await action;
  if (context.mounted && (!ok || success != null)) showMessage(context, ok ? success! : saveError);
  return ok;
}

Future<bool> confirm(BuildContext context,
        {required String title, required String body, required String action}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(action)),
        ],
      ),
    ) ??
    false;

/// Evet/hayır sorusu; pencere kapatılırsa null döner ve işlem yapılmaz.
Future<bool?> askYesNo(BuildContext context,
        {required String title, required String body, required String yes, required String no}) =>
    showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(no)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(yes)),
        ],
      ),
    );

/// Girilmiş bir işlemin düzenli ödemenin kendisi olup olmadığını sorar.
Future<bool?> askSamePayment(BuildContext context, MoneyEntry e, RecurringItem item, DateTime due) =>
    askYesNo(context,
        title: 'Aynı ödeme mi?',
        body: '${formatDate(e.date)} tarihli ${formatKurus(e.amountKurus)} işlem, '
            '"${item.name}" kaydının ${formatDate(due)} ödemesi olabilir. '
            'Aynıysa bir kez sayılır.',
        yes: 'Evet, aynı işlem',
        no: 'Hayır, ayrı');
