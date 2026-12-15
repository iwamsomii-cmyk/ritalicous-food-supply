import 'unit_service.dart';

/// One sellable pack of the official Ritalicious price list
/// ("Product Portfolio & Pricing Reference", 26 November 2026).
/// Product name, pack size and price are FIXED here: the user never types them.
class CatalogItem {
  final String product;

  /// Pack size with its unit, exactly as in the price list ("250ml", "1kg", "62.5g").
  final String size;

  /// Price of ONE pack of this size (TZS).
  final double price;

  /// How the price was worked out (shown under the price).
  final String basis;

  /// What one counted piece is called ("chupa" for oil bottles, "pakiti" for the rest).
  final String noun;
  const CatalogItem(this.product, this.size, this.price, this.basis, this.noun);

  Measure get measure => UnitService.parse(size)!;
  String get label => '$product $size';
}

class Catalog {
  static const _a = 'Asili';
  static const _p = 'pakiti';
  static const _b = 'chupa';

  static const items = <CatalogItem>[
    CatalogItem('Pumpkin Seed Oil', '250ml', 15000, _a, _b),
    CatalogItem('Pumpkin Seed Oil', '125ml', 7500, 'Nusu ya 250ml', _b),
    CatalogItem('Pumpkin Seed Oil', '62.5ml', 3750, 'Robo ya 250ml', _b),
    CatalogItem('Pumpkin Seed Oil', '120ml', 7000, _a, _b),
    CatalogItem('Pumpkin Seed Oil', '60ml', 3500, 'Nusu ya 120ml', _b),
    CatalogItem('Pumpkin Seed Oil', '30ml', 1750, 'Robo ya 120ml', _b),
    CatalogItem('Mixed Nuts', '1kg', 60000, 'Imethibitishwa na biashara', _p),
    CatalogItem('Mixed Nuts', '250g', 15000, _a, _p),
    CatalogItem('Mixed Nuts', '125g', 7500, 'Nusu ya 250g', _p),
    CatalogItem('Mixed Nuts', '62.5g', 3750, 'Robo ya 250g', _p),
    CatalogItem('Cashew Nuts', '1kg', 25000, _a, _p),
    CatalogItem('Cashew Nuts', '500g', 12500, 'Nusu ya 1kg', _p),
    CatalogItem('Cashew Nuts', '250g', 6250, 'Robo ya 1kg', _p),
    CatalogItem('Magnesium Mix', '500g', 25000, _a, _p),
    CatalogItem('Magnesium Mix', '250g', 12500, 'Nusu ya 500g', _p),
    CatalogItem('Magnesium Mix', '125g', 6250, 'Robo ya 500g', _p),
    CatalogItem('Brain Booster Powder', '1kg', 50000, _a, _p),
    CatalogItem('Brain Booster Powder', '500g', 25000, 'Nusu ya 1kg', _p),
    CatalogItem('Brain Booster Powder', '250g', 12500, 'Robo ya 1kg', _p),
    CatalogItem('Red Millet Flour', '1kg', 5000, _a, _p),
    CatalogItem('Red Millet Flour', '500g', 2500, 'Nusu ya 1kg', _p),
    CatalogItem('Red Millet Flour', '250g', 1250, 'Robo ya 1kg', _p),
    CatalogItem('Pumpkin Seed Flour', '1kg', 25000, _a, _p),
    CatalogItem('Pumpkin Seed Flour', '500g', 12500, 'Sawia na 1kg', _p),
    CatalogItem('Pumpkin Seed Flour', '200g', 5000, 'Bei iliyotolewa', _p),
    CatalogItem('Pumpkin Seeds', '1kg', 15000, _a, _p),
    CatalogItem('Pumpkin Seeds', '500g', 7500, _a, _p),
    CatalogItem('Pumpkin Seeds', '200g', 5000, 'Bei iliyotolewa', _p),
  ];

  /// Product names in the order of the price list.
  static List<String> get products {
    final out = <String>[];
    for (final i in items) {
      if (!out.contains(i.product)) out.add(i.product);
    }
    return out;
  }

  static List<CatalogItem> of(String product) => items.where((i) => i.product == product).toList();
}
