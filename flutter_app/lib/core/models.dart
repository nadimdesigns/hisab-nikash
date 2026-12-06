import 'dart:convert';

/// The data model is the web app's: the same records, with the same JSON, so an account's shop
/// (items, sales, purchases, dues, payments, customer profiles) is the same on the web and in this app.
/// Unknown fields are kept and written back, so a newer web version never loses data here.

num _n(num v) => v == v.roundToDouble() && v.abs() < 9e15 ? v.toInt() : v;

double _d(dynamic v, [double fallback = 0]) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? fallback;
  return fallback;
}

String _s(dynamic v, [String fallback = '']) => v is String ? v : (v == null ? fallback : v.toString());

Map<String, dynamic> _extra(Map<String, dynamic> json, Set<String> known) =>
    {for (final e in json.entries) if (!known.contains(e.key)) e.key: e.value};

/// JSON with sorted keys and integral numbers written as integers, so the same record always gives the
/// same text (used to notice edits and to compare with the cloud copy).
String stableJson(Object? value) => jsonEncode(_canon(value));

Object? _canon(Object? v) {
  if (v is Map) {
    final keys = v.keys.map((k) => k.toString()).toList()..sort();
    return {for (final k in keys) k: _canon(v[k])};
  }
  if (v is List) return v.map(_canon).toList();
  if (v is num) return _n(v);
  return v;
}

// ---- units -------------------------------------------------------------------------------------

class UnitDef {
  const UnitDef(this.code, this.label, this.step, this.decimal);
  final String code;
  final String label;
  final double step;
  final bool decimal;
}

const List<UnitDef> units = [
  UnitDef('kg', 'কেজি', 0.25, true),
  UnitDef('gram', 'গ্রাম', 50, false),
  UnitDef('litre', 'লিটার', 0.5, true),
  UnitDef('ml', 'মিলি', 100, false),
  UnitDef('piece', 'পিস', 1, false),
  UnitDef('dozen', 'ডজন', 1, false),
  UnitDef('hali', 'হালি', 1, false),
  UnitDef('bosta', 'বস্তা', 1, false),
  UnitDef('packet', 'প্যাকেট', 1, false),
];

UnitDef unitDef(String? code) => units.firstWhere((u) => u.code == code, orElse: () => units[4]);
String unitLabel(String? code) => unitDef(code).label;

double roundQty(double n) => (n * 1000).roundToDouble() / 1000;
double round2(double n) => (n * 100).roundToDouble() / 100;

// ---- templates (starter items and the shop catalog) ----------------------------------------------

class TemplateItem {
  const TemplateItem({
    required this.id,
    required this.name,
    required this.category,
    required this.unit,
    required this.costPrice,
    required this.sellPrice,
    required this.initialStock,
    required this.reorderLevel,
  });
  final String id;
  final String name;
  final String category;
  final String unit;
  final double costPrice;
  final double sellPrice;
  final double initialStock;
  final double reorderLevel;
}

// ---- items -------------------------------------------------------------------------------------

class Product {
  Product({
    required this.id,
    required this.name,
    this.sku = '',
    this.category = '',
    this.unit = 'piece',
    this.batch = '',
    this.expiry = '',
    this.stock = 0,
    this.reorderLevel = 10,
    this.costPrice = 0,
    this.sellPrice = 0,
    this.barcode,
    this.aliases,
    Map<String, dynamic>? extra,
  }) : extra = extra ?? const {};

  final String id;
  String name;
  String sku;
  String category;
  String unit;
  String batch;
  String expiry;
  double stock;
  double reorderLevel;
  double costPrice;
  double sellPrice;
  String? barcode;
  List<String>? aliases;
  final Map<String, dynamic> extra;

  static const _known = {
    'id', 'name', 'sku', 'category', 'unit', 'batch', 'expiry', 'stock', 'reorderLevel', 'costPrice', 'sellPrice', 'barcode', 'aliases'
  };

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: _s(j['id']),
        name: _s(j['name']),
        sku: _s(j['sku']),
        category: _s(j['category']),
        unit: _s(j['unit'], 'piece'),
        batch: _s(j['batch']),
        expiry: _s(j['expiry']),
        stock: _d(j['stock']),
        reorderLevel: _d(j['reorderLevel'], 10),
        costPrice: _d(j['costPrice']),
        sellPrice: _d(j['sellPrice']),
        barcode: j['barcode'] is String ? j['barcode'] as String : null,
        aliases: j['aliases'] is List ? (j['aliases'] as List).map((e) => e.toString()).toList() : null,
        extra: _extra(j, _known),
      );

  Map<String, dynamic> toJson() => {
        ...extra,
        'id': id,
        'name': name,
        'sku': sku,
        'category': category,
        'unit': unit,
        'batch': batch,
        'expiry': expiry,
        'stock': _n(stock),
        'reorderLevel': _n(reorderLevel),
        'costPrice': _n(costPrice),
        'sellPrice': _n(sellPrice),
        if (barcode != null) 'barcode': barcode,
        if (aliases != null) 'aliases': aliases,
      };

  Product copy() => Product.fromJson(jsonDecode(jsonEncode(toJson())) as Map<String, dynamic>);
}

// ---- sales -------------------------------------------------------------------------------------

class SaleItem {
  SaleItem({required this.productId, required this.name, required this.qty, required this.unitPrice, this.unitCost = 0, Map<String, dynamic>? extra})
      : extra = extra ?? const {};
  final String productId;
  final String name;
  final double qty;
  final double unitPrice;
  final double unitCost;
  final Map<String, dynamic> extra;

  static const _known = {'productId', 'name', 'qty', 'unitPrice', 'unitCost'};

  factory SaleItem.fromJson(Map<String, dynamic> j) => SaleItem(
        productId: _s(j['productId']),
        name: _s(j['name']),
        qty: _d(j['qty'], 1),
        unitPrice: _d(j['unitPrice']),
        unitCost: _d(j['unitCost']),
        extra: _extra(j, _known),
      );

  Map<String, dynamic> toJson() => {
        ...extra,
        'productId': productId,
        'name': name,
        'qty': _n(qty),
        'unitPrice': _n(unitPrice),
        'unitCost': _n(unitCost),
      };
}

enum PaymentStatus { paid, partial, unpaid }

class Sale {
  Sale({
    required this.id,
    required this.date,
    required this.customer,
    required this.items,
    required this.total,
    required this.cost,
    this.saleType,
    this.amountPaid,
    Map<String, dynamic>? extra,
  }) : extra = extra ?? const {};

  final String id;
  final String date;
  String customer;
  List<SaleItem> items;
  double total;
  double cost;
  String? saleType; // 'cash' | 'credit'
  double? amountPaid;
  final Map<String, dynamic> extra;

  bool get isCredit => saleType == 'credit';

  /// What was received so far: cash sales in full, credit sales as paid.
  double get paid => (amountPaid ?? (isCredit ? 0 : total)).clamp(0, total).toDouble();
  double get outstanding => round2(total - paid);

  PaymentStatus get status {
    final p = amountPaid ?? (isCredit ? 0 : total);
    if (p >= total) return PaymentStatus.paid;
    if (p <= 0) return PaymentStatus.unpaid;
    return PaymentStatus.partial;
  }

  static const _known = {'id', 'date', 'customer', 'items', 'total', 'cost', 'saleType', 'amountPaid'};

  factory Sale.fromJson(Map<String, dynamic> j) => Sale(
        id: _s(j['id']),
        date: _s(j['date']),
        customer: _s(j['customer']),
        items: (j['items'] is List ? j['items'] as List : const [])
            .whereType<Map>()
            .map((e) => SaleItem.fromJson(e.cast<String, dynamic>()))
            .toList(),
        total: _d(j['total']),
        cost: _d(j['cost']),
        saleType: j['saleType'] is String ? j['saleType'] as String : null,
        amountPaid: j['amountPaid'] is num ? (j['amountPaid'] as num).toDouble() : null,
        extra: _extra(j, _known),
      );

  Map<String, dynamic> toJson() => {
        ...extra,
        'id': id,
        'date': date,
        'customer': customer,
        'items': items.map((e) => e.toJson()).toList(),
        'total': _n(total),
        'cost': _n(cost),
        if (saleType != null) 'saleType': saleType,
        if (amountPaid != null) 'amountPaid': _n(amountPaid!),
      };
}

// ---- purchases ---------------------------------------------------------------------------------

class PurchaseItem {
  PurchaseItem({required this.productId, required this.name, required this.qty, required this.unitCost, Map<String, dynamic>? extra})
      : extra = extra ?? const {};
  final String productId;
  final String name;
  final double qty;
  final double unitCost;
  final Map<String, dynamic> extra;

  static const _known = {'productId', 'name', 'qty', 'unitCost'};

  factory PurchaseItem.fromJson(Map<String, dynamic> j) => PurchaseItem(
        productId: _s(j['productId']),
        name: _s(j['name']),
        qty: _d(j['qty'], 1),
        unitCost: _d(j['unitCost']),
        extra: _extra(j, _known),
      );

  Map<String, dynamic> toJson() => {...extra, 'productId': productId, 'name': name, 'qty': _n(qty), 'unitCost': _n(unitCost)};
}

class Purchase {
  Purchase({
    required this.id,
    required this.date,
    required this.supplier,
    this.supplierCompany,
    this.supplierPhone,
    required this.items,
    required this.total,
    Map<String, dynamic>? extra,
  }) : extra = extra ?? const {};

  final String id;
  final String date;
  final String supplier;
  final String? supplierCompany;
  final String? supplierPhone;
  final List<PurchaseItem> items;
  final double total;
  final Map<String, dynamic> extra;

  static const _known = {'id', 'date', 'supplier', 'supplierCompany', 'supplierPhone', 'items', 'total'};

  factory Purchase.fromJson(Map<String, dynamic> j) => Purchase(
        id: _s(j['id']),
        date: _s(j['date']),
        supplier: _s(j['supplier']),
        supplierCompany: j['supplierCompany'] is String ? j['supplierCompany'] as String : null,
        supplierPhone: j['supplierPhone'] is String ? j['supplierPhone'] as String : null,
        items: (j['items'] is List ? j['items'] as List : const [])
            .whereType<Map>()
            .map((e) => PurchaseItem.fromJson(e.cast<String, dynamic>()))
            .toList(),
        total: _d(j['total']),
        extra: _extra(j, _known),
      );

  Map<String, dynamic> toJson() => {
        ...extra,
        'id': id,
        'date': date,
        'supplier': supplier,
        if (supplierCompany != null) 'supplierCompany': supplierCompany,
        if (supplierPhone != null) 'supplierPhone': supplierPhone,
        'items': items.map((e) => e.toJson()).toList(),
        'total': _n(total),
      };
}

// ---- standalone dues, payments, customer profiles ------------------------------------------------

/// A due kept outside the sales (older "due sale" entries). Fields it does not know are kept as they are.
class DueEntry {
  DueEntry({required this.id, required this.date, required this.customer, required this.total, Map<String, dynamic>? extra})
      : extra = extra ?? const {};
  final String id;
  final String date;
  final String customer;
  double total;
  final Map<String, dynamic> extra;

  static const _known = {'id', 'date', 'customer', 'total'};

  factory DueEntry.fromJson(Map<String, dynamic> j) =>
      DueEntry(id: _s(j['id']), date: _s(j['date']), customer: _s(j['customer']), total: _d(j['total']), extra: _extra(j, _known));

  Map<String, dynamic> toJson() => {...extra, 'id': id, 'date': date, 'customer': customer, 'total': _n(total)};
}

class PaymentEntry {
  PaymentEntry({
    required this.id,
    required this.date,
    required this.customer,
    required this.amount,
    this.allocatedToDues,
    this.note,
    Map<String, dynamic>? extra,
  }) : extra = extra ?? const {};
  final String id;
  final String date;
  final String customer;
  final double amount;
  final double? allocatedToDues;
  final String? note;
  final Map<String, dynamic> extra;

  static const _known = {'id', 'date', 'customer', 'amount', 'allocatedToDues', 'note'};

  factory PaymentEntry.fromJson(Map<String, dynamic> j) => PaymentEntry(
        id: _s(j['id']),
        date: _s(j['date']),
        customer: _s(j['customer']),
        amount: _d(j['amount']),
        allocatedToDues: j['allocatedToDues'] is num ? (j['allocatedToDues'] as num).toDouble() : null,
        note: j['note'] is String ? j['note'] as String : null,
        extra: _extra(j, _known),
      );

  Map<String, dynamic> toJson() => {
        ...extra,
        'id': id,
        'date': date,
        'customer': customer,
        'amount': _n(amount),
        if (allocatedToDues != null) 'allocatedToDues': _n(allocatedToDues!),
        if (note != null) 'note': note,
      };
}

class CustomerProfile {
  CustomerProfile({this.phone, this.email, this.address, this.notes, Map<String, dynamic>? extra}) : extra = extra ?? const {};
  String? phone;
  String? email;
  String? address;
  String? notes;
  final Map<String, dynamic> extra;

  static const _known = {'phone', 'email', 'address', 'notes'};

  factory CustomerProfile.fromJson(Map<String, dynamic> j) => CustomerProfile(
        phone: j['phone'] is String ? j['phone'] as String : null,
        email: j['email'] is String ? j['email'] as String : null,
        address: j['address'] is String ? j['address'] as String : null,
        notes: j['notes'] is String ? j['notes'] as String : null,
        extra: _extra(j, _known),
      );

  Map<String, dynamic> toJson() => {
        ...extra,
        if (phone != null) 'phone': phone,
        if (email != null) 'email': email,
        if (address != null) 'address': address,
        if (notes != null) 'notes': notes,
      };
}
