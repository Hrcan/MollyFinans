import 'package:material_ui/material_ui.dart';
import '../domain/models.dart';

class Category {
  const Category(this.id, this.name, this.icon, this.kind);
  final String id;
  final String name;
  final IconData icon;
  final EntryKind kind;
}

const categories = [
  Category('market', 'Market', Icons.shopping_basket_outlined, EntryKind.expense),
  Category('konut', 'Kira ve konut', Icons.home_outlined, EntryKind.expense),
  Category('fatura', 'Faturalar', Icons.receipt_long_outlined, EntryKind.expense),
  Category('ulasim', 'Ulaşım', Icons.directions_bus_outlined, EntryKind.expense),
  Category('yeme', 'Yeme içme', Icons.restaurant_outlined, EntryKind.expense),
  Category('eglence', 'Dijital ve eğlence', Icons.movie_outlined, EntryKind.expense),
  Category('saglik', 'Sağlık', Icons.favorite_outline, EntryKind.expense),
  Category('giyim', 'Giyim', Icons.checkroom_outlined, EntryKind.expense),
  Category('borc', 'Kredi ve borç', Icons.credit_card_outlined, EntryKind.expense),
  Category('diger', 'Diğer', Icons.category_outlined, EntryKind.expense),
  Category('maas', 'Maaş', Icons.work_outline, EntryKind.income),
  Category('ek_gelir', 'Ek gelir', Icons.add_card_outlined, EntryKind.income),
  Category('diger_gelir', 'Diğer gelir', Icons.savings_outlined, EntryKind.income),
];

/// Tanınmayan kimlikte "Diğer" kategorisine düşer.
Category categoryOf(String id) => categories.firstWhere((c) => c.id == id,
    orElse: () => categories.firstWhere((c) => c.id == 'diger'));
