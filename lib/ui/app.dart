import 'package:material_ui/material_ui.dart';
import '../domain/models.dart';
import '../state/app_controller.dart';
import 'entries_screen.dart';
import 'forms.dart';
import 'home_screen.dart';
import 'settings_screen.dart';
import 'subscriptions_screen.dart';
import 'theme.dart';
import 'widgets.dart';

class MollyFinansApp extends StatelessWidget {
  const MollyFinansApp({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) => AppScope(
        controller: controller,
        child: Builder(
          builder: (context) => MaterialApp(
            title: 'MollyFinans',
            debugShowCheckedModeBanner: false,
            theme: mollyTheme(Brightness.light),
            darkTheme: mollyTheme(Brightness.dark),
            themeMode: switch (AppScope.of(context).data.themeMode) {
              AppTheme.system => ThemeMode.system,
              AppTheme.light => ThemeMode.light,
              AppTheme.dark => ThemeMode.dark,
            },
            locale: const Locale('tr'),
            supportedLocales: const [Locale('tr')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: const _Shell(),
          ),
        ),
      );
}

const _tabs = [
  ('Özet', Icons.calculate_outlined),
  ('İşlemler', Icons.receipt_long_outlined),
  ('Abonelikler', Icons.autorenew),
  ('Ayarlar', Icons.settings_outlined),
];

class _Shell extends StatefulWidget {
  const _Shell();
  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    if (app.loadFailed) return const Scaffold(body: LoadErrorScreen());
    if (!app.loaded) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final wide = MediaQuery.sizeOf(context).width >= 840;
    final page = switch (_index) {
      0 => const HomeScreen(),
      1 => const EntriesScreen(),
      2 => const SubscriptionsScreen(),
      _ => const SettingsScreen(),
    };
    void select(int i) => setState(() => _index = i);
    final addLabel = _index == 2 ? 'Düzenli kayıt ekle' : 'İşlem ekle';
    void add() => _index == 2 ? openRecurringForm(context) : openEntryForm(context);
    final colors = MollyColors.of(context);
    return Scaffold(
      body: wide
          ? Row(children: [
              SafeArea(
                child: NavigationRail(
                  leading: _index == 3
                      ? null
                      : FloatingActionButton(
                          key: const Key('add'),
                          tooltip: addLabel,
                          elevation: 0,
                          onPressed: add,
                          child: const Icon(Icons.add),
                        ),
                  labelType: NavigationRailLabelType.all,
                  selectedIndex: _index,
                  onDestinationSelected: select,
                  destinations: [
                    for (final (label, icon) in _tabs)
                      NavigationRailDestination(icon: Icon(icon), label: Text(label)),
                  ],
                ),
              ),
              Expanded(child: page),
            ])
          : page,
      bottomNavigationBar: wide
          ? null
          // DEĞİŞİKLİK (2026-12-25): Ekleme düğmesi menünün üstünde sabit satırda (tablette yan menüde).
          // Neden: yüzen düğme tutarların ve "Ödendi" düğmesinin üstünü kapatıyordu.
          // ESKİ: floatingActionButton: _index == 3 ? null : FloatingActionButton(
          //     key: const Key('add'), onPressed: ..., child: const Icon(Icons.add)),
          : Column(mainAxisSize: MainAxisSize.min, children: [
              if (_index != 3)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: FilledButton.icon(
                    key: const Key('add'),
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.coin,
                      foregroundColor: colors.onCoin,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: add,
                    icon: const Icon(Icons.add),
                    label: Text(addLabel),
                  ),
                ),
              NavigationBar(
                selectedIndex: _index,
                onDestinationSelected: select,
                destinations: [
                  for (final (label, icon) in _tabs)
                    NavigationDestination(icon: Icon(icon), label: label),
                ],
              ),
            ]),
    );
  }
}
