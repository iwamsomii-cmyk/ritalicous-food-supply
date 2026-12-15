import '../models/business_models.dart';
import 'catalog.dart';
import 'unit_service.dart';

/// One pack size of one product (e.g. Pumpkin Seed Oil 250ml): the fixed price
/// from the catalog plus the opening / closing COUNT the user typed (in packs).
class PackLine {
  final CatalogItem item;

  /// The saved count row (null = nothing typed yet for this pack).
  final Inventory? stock;
  const PackLine(this.item, this.stock);

  bool get counted => stock != null;
  double get price => item.price;
  double get opening => stock?.openingQty ?? 0;

  /// null = closing not typed yet.
  double? get closing => stock?.closingQty;

  /// Closing not typed yet = nothing sold yet (never "everything sold").
  double get closingEff => closing ?? opening;
  double get sold => StockCalc.soldQty(opening, closingEff);
  double get revenue => sold * price;
  double get openingValue => opening * price;
  double get closingValue => closingEff * price;
  bool get closingAboveOpening => closing != null && closing! > opening;

  /// "4 x 250ml = 1 l"
  String get soldText {
    final m = item.measure;
    final base = '${StockCalc.qty(sold)} × ${item.size}';
    if (m.family == UnitFamily.count) return base;
    return '$base = ${UnitService.pretty(sold * m.base, m.family)}';
  }
}

/// All pack sizes of ONE product.
class ProductLine {
  final String name;
  final List<PackLine> packs;
  const ProductLine(this.name, this.packs);

  double get revenue => packs.fold<double>(0, (s, p) => s + p.revenue);
  double get openingValue => packs.fold<double>(0, (s, p) => s + p.openingValue);
  double get closingValue => packs.fold<double>(0, (s, p) => s + p.closingValue);
  bool get hasInventory => packs.any((p) => p.counted);
  bool get hasPrice => true;

  /// "4×250ml, 2×125ml" (only packs that were sold).
  String get soldSummary => packs.where((p) => p.sold > 0).map((p) => '${StockCalc.qty(p.sold)}×${p.item.size}').join(', ');
}

class StockCalc {
  static String key(String name) => name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// Sold quantity of one count. Never negative.
  static double soldQty(double opening, double closing) => opening > closing ? opening - closing : 0;

  static bool _same(Inventory i, CatalogItem it) {
    if (key(i.product) != key(it.product)) return false;
    final m = i.measure, c = it.measure;
    return m.family == c.family && (m.base - c.base).abs() < 1e-9;
  }

  /// The saved count row of a catalog pack (null when none).
  static Inventory? match(List<Inventory> inventory, CatalogItem it) {
    for (final i in inventory) {
      if (_same(i, it)) return i;
    }
    return null;
  }

  /// One line per catalog product, in the order of the price list.
  static List<ProductLine> lines(List<Inventory> inventory) => [
        for (final p in Catalog.products) ProductLine(p, [for (final it in Catalog.of(p)) PackLine(it, match(inventory, it))]),
      ];

  static String qty(double x) => UnitService.num(x);
}

class DashboardData {
  final double revenue, openingStock, closingStock, expenses, netProfit, temporaryNetProfit;
  final Map<String,double> salesByProduct, expensesByCategory;
  final List<ProductLine> lines;
  Map<String,double> get financialMetrics => {
    'Total Revenue': revenue,
    'Opening Stock': openingStock,
    'Closing Stock': closingStock,
    'Total Expenses': expenses,
    '1. Net Profit': netProfit,
  };
  double shareOf(ProductLine l) => revenue > 0 ? l.revenue / revenue : 0;
  /// Net profit split by revenue share. Expenses are not recorded per product,
  /// so this is an allocation, not an exact profit per product.
  double profitShare(ProductLine l) => netProfit * shareOf(l);
  DashboardData({required this.revenue,required this.openingStock,required this.closingStock,required this.expenses,required this.netProfit,required this.temporaryNetProfit,required this.salesByProduct,required this.expensesByCategory,required this.lines});
}

class AnalysisService {
  /// [sales] is kept only so old callers still compile: prices now come from the [Catalog].
  static DashboardData calculate(List<Sale> sales, List<Expense> expenses, List<Inventory> inventory) {
    final lines = StockCalc.lines(inventory);
    final revenue = lines.fold<double>(0,(s,x)=>s+x.revenue);
    // Stock is valued at the catalog selling price.
    final opening = lines.fold<double>(0,(s,x)=>s+x.openingValue);
    final closing = lines.fold<double>(0,(s,x)=>s+x.closingValue);
    final expenseTotal = expenses.fold<double>(0,(s,x)=>s+x.amount);
    final byProduct=<String,double>{};
    for(final x in lines) { if (x.revenue > 0) byProduct[x.name]=x.revenue; }
    final byCategory=<String,double>{};
    for(final x in expenses) byCategory[x.category]=(byCategory[x.category]??0)+x.amount;
    return DashboardData(revenue:revenue,openingStock:opening,closingStock:closing,expenses:expenseTotal,netProfit:revenue-expenseTotal,temporaryNetProfit:revenue-expenseTotal-closing,salesByProduct:byProduct,expensesByCategory:byCategory,lines:lines);
  }

  static String advice(DashboardData d) {
    if (d.revenue == 0) {
      return 'Hakuna mauzo yaliyohesabiwa bado. Jaza opening na closing stock kwenye Sales Log (idadi ya pakiti), mfumo utahesabu mauzo kwa bei zilizowekwa.';
    }
    final top = d.lines.where((x) => x.revenue > 0).toList()..sort((a,b)=>b.revenue.compareTo(a.revenue));
    final notSold = d.lines.where((x) => x.hasInventory && x.openingValue > 0 && x.revenue == 0).map((x) => x.name).toList();
    final slow = notSold.isEmpty ? '' : ' Bidhaa ambazo hazijauzwa kabisa: ${notSold.join(', ')}.';
    final margin = d.netProfit / d.revenue;
    if (margin < 0) return 'Tahadhari: matumizi yamezidi mapato. Pitia expense categories na punguza gharama zisizo za lazima. Mapato makubwa zaidi yanatoka ${top.first.name}.$slow';
    if (d.temporaryNetProfit < d.netProfit * .5) return 'Stock ya mwisho inaathiri temporary net profit kwa kiasi kikubwa. Fuatilia mzunguko wa stock na mauzo yake.$slow';
    if (margin < .15) return 'Faida ni chanya lakini margin ni ndogo. Fuatilia bei, quantity sold na gharama za uendeshaji kabla ya kuongeza matumizi. Bidhaa inayoongoza: ${top.first.name}.$slow';
    final share = (d.shareOf(top.first) * 100).toStringAsFixed(0);
    final last = top.length > 1 ? ' Bidhaa yenye mauzo madogo zaidi ni ${top.last.name}.' : '';
    return 'Mwelekeo wa mauzo unaongozwa zaidi na ${top.first.name} ($share% ya mapato).$last$slow';
  }
}
