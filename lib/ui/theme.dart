import 'package:material_ui/material_ui.dart';

/// Marka renkleri: petrol mürekkebi zemin, madeni para sarısı vurgu.
class MollyColors extends ThemeExtension<MollyColors> {
  const MollyColors({
    required this.income,
    required this.expense,
    required this.panel,
    required this.onPanel,
    required this.panelMuted,
    required this.coin,
    required this.onCoin,
  });

  final Color income, expense, panel, onPanel, panelMuted, coin, onCoin;

  static const light = MollyColors(
    income: Color(0xFF0B7056),
    expense: Color(0xFFAD2348),
    panel: Color(0xFF0E3B43),
    onPanel: Color(0xFFFFFFFF),
    panelMuted: Color(0xFFB9D3D4),
    coin: Color(0xFFF5BB45),
    onCoin: Color(0xFF26200B),
  );

  static const dark = MollyColors(
    income: Color(0xFF6BD6AE),
    expense: Color(0xFFFF9AAD),
    panel: Color(0xFF14444D),
    onPanel: Color(0xFFFFFFFF),
    panelMuted: Color(0xFFB9D3D4),
    coin: Color(0xFFF5BB45),
    onCoin: Color(0xFF26200B),
  );

  static MollyColors of(BuildContext context) => Theme.of(context).extension<MollyColors>()!;

  @override
  MollyColors copyWith() => this;

  @override
  MollyColors lerp(MollyColors? other, double t) => t < 0.5 ? this : (other ?? this);
}

ThemeData mollyTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final colors = isDark ? MollyColors.dark : MollyColors.light;
  final background = isDark ? const Color(0xFF0A2227) : const Color(0xFFE9F0F1);
  final surface = isDark ? const Color(0xFF112F36) : const Color(0xFFFFFFFF);
  final ink = isDark ? const Color(0xFFE8F1F1) : const Color(0xFF102A30);
  final muted = isDark ? const Color(0xFFA9C0C3) : const Color(0xFF4A6469);
  final primary = isDark ? const Color(0xFF8CCBD3) : const Color(0xFF0E5560);
  final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF0E3B43), brightness: brightness)
      .copyWith(
    primary: primary,
    onPrimary: isDark ? const Color(0xFF06262B) : Colors.white,
    surface: background,
    surfaceContainerLowest: surface,
    surfaceContainerLow: surface,
    surfaceContainer: surface,
    onSurface: ink,
    onSurfaceVariant: muted,
    outlineVariant: isDark ? const Color(0xFF28494F) : const Color(0xFFCFDCDD),
    error: colors.expense,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    extensions: [colors],
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colors.coin,
      foregroundColor: colors.onCoin,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: surface,
      indicatorColor: colors.coin,
      iconTheme: WidgetStateProperty.resolveWith((s) =>
          IconThemeData(color: s.contains(WidgetState.selected) ? colors.onCoin : muted)),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: surface,
      indicatorColor: colors.coin,
      selectedIconTheme: IconThemeData(color: colors.onCoin),
      unselectedIconTheme: IconThemeData(color: muted),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

/// Rakamların alt alta hizalanması için eşit genişlikte rakam kullanır.
extension MoneyStyle on TextStyle {
  TextStyle get figures => copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}
