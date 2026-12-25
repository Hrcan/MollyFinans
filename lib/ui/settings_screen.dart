import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../data/app_store.dart';
import '../domain/models.dart';
import '../domain/money.dart';
import '../state/app_controller.dart';
import 'amount_formatter.dart';
import 'theme.dart';
import 'widgets.dart';

const appVersion = '0.1.1';

/// Yedek dosyası seçtirir ve onaydan sonra geri yükler. Dosya geçersizse
/// mevcut kayıtlara dokunmaz.
Future<void> restoreFromFile(BuildContext context, AppController app) async {
  AppData data;
  try {
    final file = await FilePicker.pickFile(dialogTitle: 'Yedek dosyasını seç');
    if (file == null) return;
    data = decodeBackup(utf8.decode(await file.readAsBytes()));
  } on BackupFormatException catch (e) {
    if (context.mounted) showMessage(context, 'Bu dosya geri yüklenemez: ${e.reason}.');
    return;
  } catch (_) {
    if (context.mounted) showMessage(context, 'Dosya okunamadı. Başka bir yedek dosyası seç.');
    return;
  }
  if (!context.mounted) return;
  final ok = await confirm(context,
      title: 'Yedek geri yüklensin mi?',
      body: 'Yedekte ${data.entries.length} işlem ve ${data.recurring.length} düzenli kayıt var. '
          'Bu cihazdaki kayıtların yerine geçecek.',
      action: 'Geri yükle');
  if (!ok || !context.mounted) return;
  final hadData = app.loaded;
  final old = app.data;
  if (await runAction(context, app.restore(data)) && context.mounted) {
    showMessage(context, 'Yedek geri yüklendi',
        action: hadData
            ? SnackBarAction(label: 'Geri al', onPressed: () => app.restore(old))
            : null);
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _backup(BuildContext context, AppController app) async {
    final t = app.today;
    String two(int n) => n.toString().padLeft(2, '0');
    try {
      final uri = await FilePicker.saveFile(
        fileName: 'mollyfinans-yedek-${t.year}-${two(t.month)}-${two(t.day)}.json',
        bytes: utf8.encode(encodeBackup(app.data)),
        mimeType: 'application/json',
      );
      if (uri != null && context.mounted) showMessage(context, 'Yedek dosyası kaydedildi');
    } catch (_) {
      if (context.mounted) showMessage(context, 'Yedek kaydedilemedi. Başka bir konum seç.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final opening = app.data.openingBalanceKurus;
    return PageBody(children: [
      const PageTitle('Ayarlar'),
      const SectionTitle('Hesap'),
      ListTile(
        leading: const Icon(Icons.account_balance_wallet_outlined),
        title: const Text('Başlangıç durumu'),
        subtitle: Text(opening < 0
            ? '${formatKurus(-opening)} borçla başladın'
            : '${formatKurus(opening)} birikimle başladın'),
        onTap: () => showDialog<void>(
            context: context, builder: (_) => _OpeningBalanceDialog(app: app, value: opening)),
      ),
      const SectionTitle('Görünüm'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: DropdownButtonFormField<AppTheme>(
          initialValue: app.data.themeMode,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Tema'),
          items: const [
            DropdownMenuItem(value: AppTheme.system, child: Text('Cihaz ayarı')),
            DropdownMenuItem(value: AppTheme.light, child: Text('Açık')),
            DropdownMenuItem(value: AppTheme.dark, child: Text('Koyu')),
          ],
          onChanged: (v) => runAction(context, app.setThemeMode(v!)),
        ),
      ),
      const SectionTitle('Yedek'),
      ListTile(
        leading: const Icon(Icons.save_alt),
        title: const Text('Yedek dosyası kaydet'),
        subtitle: const Text('Dosya şifresizdir, açan herkes kayıtlarını görebilir. '
            'Güvendiğin bir yere kaydet.'),
        onTap: () => _backup(context, app),
      ),
      ListTile(
        leading: const Icon(Icons.settings_backup_restore),
        title: const Text('Yedekten geri yükle'),
        subtitle: const Text('Bu cihazdaki kayıtların yerine yedektekiler gelir.'),
        onTap: () => restoreFromFile(context, app),
      ),
      const SectionTitle('Hakkında'),
      const ListTile(
        leading: Icon(Icons.lock_outline),
        title: Text('MollyFinans $appVersion'),
        subtitle: Text('Kayıtların yalnızca bu cihazda durur. Uygulama internete bağlanmaz.'),
      ),
    ]);
  }
}

class _OpeningBalanceDialog extends StatefulWidget {
  const _OpeningBalanceDialog({required this.app, required this.value});
  final AppController app;
  final int value;
  @override
  State<_OpeningBalanceDialog> createState() => _OpeningBalanceDialogState();
}

class _OpeningBalanceDialogState extends State<_OpeningBalanceDialog> {
  late bool _debt = widget.value < 0;
  late final _text = TextEditingController(
      text: widget.value == 0 ? '' : formatPlain(widget.value.abs()));
  final _formatter = AmountFormatter();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final raw = _text.text.trim();
    final amount = raw.isEmpty || RegExp(r'^0+([.,]0+)?$').hasMatch(raw) ? 0 : parseKurus(raw);
    if (amount == null) {
      setState(() => _error = 'Geçerli bir tutar yaz, örneğin 1.250,50');
      return;
    }
    final ok = await runAction(context, widget.app.setOpeningBalance(_debt ? -amount : amount));
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Başlangıç durumu'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('İlk kaydından önce elinde olan parayı veya borcunu yaz.'),
            RadioGroup<bool>(
              groupValue: _debt,
              onChanged: (v) => setState(() => _debt = v!),
              child: const Column(children: [
                RadioListTile(value: false, title: Text('Birikimim var')),
                RadioListTile(value: true, title: Text('Borcum var')),
              ]),
            ),
            TextField(
              controller: _text,
              inputFormatters: [_formatter],
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: 'Tutar', suffixText: '₺', errorText: _error),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')),
          FilledButton(onPressed: _save, child: const Text('Kaydet')),
        ],
      );
}

/// Veri okunamadığında çıkar; dosyalar silinmez, yeni kayıt da yapılmaz.
class LoadErrorScreen extends StatelessWidget {
  const LoadErrorScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return PageBody(maxWidth: 520, children: [
      Icon(Icons.error_outline, size: 40, color: MollyColors.of(context).expense),
      const SizedBox(height: 16),
      Text('Kayıtların okunamadı', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      const Text('Kayıt dosyası bozulmuş olabilir. Dosyayı silmedik ve üzerine yazmadık. '
          'Yeniden dene; düzelmezse bir yedek dosyasından geri yükle.'),
      const SizedBox(height: 24),
      FilledButton(onPressed: app.load, child: const Text('Yeniden dene')),
      const SizedBox(height: 8),
      OutlinedButton(
          onPressed: () => restoreFromFile(context, app), child: const Text('Yedekten geri yükle')),
    ]);
  }
}
