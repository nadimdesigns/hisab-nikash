import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'profiles.dart';
import 'roles.dart';

String newId() {
  const chars = '0123456789abcdefghijklmnopqrstuvwxyz';
  final r = Random.secure();
  return List.generate(8, (_) => chars[r.nextInt(chars.length)]).join();
}

/// What one person owes (or has paid) across sales and standalone dues.
class CustomerRow {
  CustomerRow(this.name);
  final String name;
  int purchases = 0;
  int dueEntries = 0;
  double totalBilled = 0;
  double paid = 0;
  double due = 0;
  String? lastPurchase;
}

/// All the shop's data for the signed-in account, kept on the device (SharedPreferences, one set of keys per
/// account) and mirrored to the cloud by CloudSync. Same records as the web app.
class ShopStore extends ChangeNotifier {
  ShopStore(this._prefs);
  final SharedPreferences _prefs;

  String? accountId;
  List<Product> products = [];
  List<Sale> sales = [];
  List<Purchase> purchases = [];
  List<DueEntry> dues = [];
  List<PaymentEntry> payments = [];
  Map<String, CustomerProfile> customerProfiles = {};
  /// Employees and suppliers the admin listed (shop accounts), see roles.dart.
  List<RolePerson> roster = [];
  /// Salon menu services the owner removed (by name), see salon_menu.dart.
  Set<String> hiddenServices = {};
  String? shopType;
  /// The shop's own name (edited on the account page). Null = the default, the profile's tagline.
  String? shopName;
  bool loaded = false;

  Profile get profile => profileFor(shopType);

  String _k(String name) => 'acct:$accountId:$name';

  // ---- load / save ------------------------------------------------------------------------------

  void load(String? account) {
    accountId = account;
    loaded = false;
    if (account == null) {
      products = [];
      sales = [];
      purchases = [];
      dues = [];
      payments = [];
      customerProfiles = {};
      hiddenServices = {};
      shopType = null;
      shopName = null;
      notifyListeners();
      return;
    }
    List<T> list<T>(String name, T Function(Map<String, dynamic>) f) {
      try {
        final raw = _prefs.getString(_k(name));
        if (raw == null) return [];
        return (jsonDecode(raw) as List).whereType<Map>().map((e) => f(e.cast<String, dynamic>())).toList();
      } catch (_) {
        return [];
      }
    }

    products = list('products', Product.fromJson);
    sales = list('sales', Sale.fromJson);
    purchases = list('purchases', Purchase.fromJson);
    dues = list('dues', DueEntry.fromJson);
    payments = list('payments', PaymentEntry.fromJson);
    try {
      final raw = _prefs.getString(_k('profiles'));
      customerProfiles = raw == null
          ? {}
          : (jsonDecode(raw) as Map).map((k, v) => MapEntry(k.toString(), CustomerProfile.fromJson((v as Map).cast<String, dynamic>())));
    } catch (_) {
      customerProfiles = {};
    }
    try {
      final raw = _prefs.getString(_k('roster'));
      roster = raw == null
          ? []
          : (jsonDecode(raw) as List).whereType<Map>().map((e) => RolePerson.fromJson(e.cast<String, dynamic>())).whereType<RolePerson>().toList();
    } catch (_) {
      roster = [];
    }
    hiddenServices = {...?_prefs.getStringList(_k('hidden-services'))};
    shopType = _prefs.getString(_k('shop-type'));
    shopName = _prefs.getString(_k('shop-name'));
    loaded = true;
    notifyListeners();
  }

  void _save() {
    if (accountId == null) return;
    _prefs.setString(_k('products'), jsonEncode(products.map((e) => e.toJson()).toList()));
    _prefs.setString(_k('sales'), jsonEncode(sales.map((e) => e.toJson()).toList()));
    _prefs.setString(_k('purchases'), jsonEncode(purchases.map((e) => e.toJson()).toList()));
    _prefs.setString(_k('dues'), jsonEncode(dues.map((e) => e.toJson()).toList()));
    _prefs.setString(_k('payments'), jsonEncode(payments.map((e) => e.toJson()).toList()));
    _prefs.setString(_k('profiles'), jsonEncode(customerProfiles.map((k, v) => MapEntry(k, v.toJson()))));
    _prefs.setString(_k('roster'), jsonEncode(roster.map((e) => e.toJson()).toList()));
    _prefs.setStringList(_k('hidden-services'), hiddenServices.toList());
  }

  /// For screens that changed a list directly: save and announce.
  void notifyChanged() => _changed();

  /// A local change: saved and announced (CloudSync then uploads it).
  void _changed() {
    _save();
    notifyListeners();
  }

  /// Rewrites the lists after a sync brought newer records in (does not count as a local edit by itself).
  void replaceFromSync({
    List<Product>? newProducts,
    List<Sale>? newSales,
    List<Purchase>? newPurchases,
    List<DueEntry>? newDues,
    List<PaymentEntry>? newPayments,
    Map<String, CustomerProfile>? newProfiles,
    List<RolePerson>? newRoster,
    Set<String>? newHiddenServices,
  }) {
    if (newProducts != null) products = newProducts;
    if (newSales != null) sales = newSales;
    if (newPurchases != null) purchases = newPurchases;
    if (newDues != null) dues = newDues;
    if (newPayments != null) payments = newPayments;
    if (newProfiles != null) customerProfiles = newProfiles;
    if (newRoster != null) roster = newRoster;
    if (newHiddenServices != null) hiddenServices = newHiddenServices;
    _save();
    notifyListeners();
  }

  void setShopType(String type, {bool announce = true}) {
    if (shopType == type) return;
    shopType = type;
    if (accountId != null) _prefs.setString(_k('shop-type'), type);
    if (announce) notifyListeners();
  }

  /// The name shown on the home page: the edited name, else the default (e.g. দোকানের হিসাব).
  String get displayName => (shopName != null && shopName!.trim().isNotEmpty) ? shopName!.trim() : profile.tagline;

  /// Saves the shop name (empty = back to the default). [fromSync] only stores it, a local edit also syncs.
  void setShopName(String? name, {bool fromSync = false}) {
    final v = (name == null || name.trim().isEmpty) ? null : name.trim();
    if (v == shopName) return;
    shopName = v;
    if (accountId != null) {
      if (v == null) {
        _prefs.remove(_k('shop-name'));
      } else {
        _prefs.setString(_k('shop-name'), v);
      }
    }
    if (fromSync) {
      notifyListeners();
    } else {
      _changed();
    }
  }

  /// The shell opens on the stock page once (a new shop, right after signup).
  bool openStock = false;

  /// Gives a brand-new account its starting items (called once, at signup, before the first screen).
  void seedNewAccount(String account, String type, List<TemplateItem> items, {bool openStock = false}) {
    this.openStock = openStock;
    accountId = account;
    shopType = type;
    _prefs.setString(_k('shop-type'), type);
    final today = DateTime.now();
    var i = 0;
    products = [
      for (final t in items)
        Product(
          id: 'p-${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}-${i++}-${newId().substring(0, 4)}',
          name: t.name,
          sku: '${t.category.substring(0, min(3, t.category.length)).toUpperCase()}-${100 + i}',
          category: t.category,
          unit: t.unit,
          expiry: DateTime(today.year, today.month + 10, today.day).toIso8601String().substring(0, 10),
          stock: t.initialStock,
          reorderLevel: t.reorderLevel,
          costPrice: t.costPrice,
          sellPrice: t.sellPrice,
        ),
    ];
    sales = [];
    purchases = [];
    dues = [];
    payments = [];
    customerProfiles = {};
    hiddenServices = {};
    loaded = true;
    _save();
    notifyListeners();
  }

  // ---- items ------------------------------------------------------------------------------------

  void addProduct(Product p) {
    products = [p, ...products];
    _changed();
  }

  /// Adds several catalog items at once (the shop's category picker).
  void addProducts(Iterable<Product> list) {
    products = [...list, ...products];
    _changed();
  }

  void updateProduct(String id, void Function(Product) edit) {
    final i = products.indexWhere((p) => p.id == id);
    if (i < 0) return;
    final p = products[i];
    edit(p);
    // An edited item moves to the front (most recent first).
    products = [p, ...products.where((x) => x.id != id)];
    _changed();
  }

  void hideService(String name) {
    if (hiddenServices.add(name)) _changed();
  }

  void unhideService(String name) {
    if (hiddenServices.remove(name)) _changed();
  }

  void deleteProduct(String id) {
    products = products.where((p) => p.id != id).toList();
    _changed();
  }

  void restoreProduct(Product p, int index) {
    if (products.any((x) => x.id == p.id)) return;
    final at = index.clamp(0, products.length);
    products = [...products.sublist(0, at), p, ...products.sublist(at)];
    _changed();
  }

  // ---- sales and purchases ------------------------------------------------------------------------

  /// Records a sale (or an income entry). Returns null when stock is short (shops only).
  Sale? recordSale({required String customer, required List<SaleItem> items, String saleType = 'cash', double? amountPaid}) {
    final tracks = profile.tracksStock;
    if (tracks) {
      for (final it in items) {
        final m = products.where((x) => x.id == it.productId).firstOrNull;
        if (m == null || m.stock < it.qty) return null;
      }
    }
    final total = roundQty(items.fold(0.0, (s, it) => s + it.qty * it.unitPrice));
    final cost = roundQty(items.fold(0.0, (s, it) => s + it.qty * it.unitCost));
    final sale = Sale(
      id: newId(),
      date: DateTime.now().toUtc().toIso8601String(),
      customer: customer,
      items: items,
      total: total,
      cost: cost,
      saleType: saleType,
      amountPaid: amountPaid ?? (saleType == 'credit' ? 0 : total),
    );
    sales = [sale, ...sales];
    if (tracks) {
      for (final it in items) {
        final m = products.where((x) => x.id == it.productId).firstOrNull;
        if (m != null) m.stock = roundQty(m.stock - it.qty);
      }
    }
    _changed();
    return sale;
  }

  void updateSale(String id, {double? amountPaid}) {
    final i = sales.indexWhere((s) => s.id == id);
    if (i < 0) return;
    final s = sales[i];
    if (amountPaid != null) {
      final paid = amountPaid.clamp(0, s.total).toDouble();
      s.amountPaid = paid;
    }
    _changed();
  }

  void deleteSale(String id) {
    sales = sales.where((s) => s.id != id).toList();
    _changed();
  }

  void deletePurchase(String id) {
    purchases = purchases.where((p) => p.id != id).toList();
    _changed();
  }

  Purchase recordPurchase({required String supplier, String? company, String? phone, required List<PurchaseItem> items}) {
    final total = roundQty(items.fold(0.0, (s, it) => s + it.qty * it.unitCost));
    final p = Purchase(
      id: newId(),
      date: DateTime.now().toUtc().toIso8601String(),
      supplier: supplier,
      supplierCompany: company,
      supplierPhone: phone,
      items: items,
      total: total,
    );
    purchases = [p, ...purchases];
    if (profile.tracksStock) {
      for (final it in items) {
        final m = products.where((x) => x.id == it.productId).firstOrNull;
        if (m != null) m.stock = roundQty(m.stock + it.qty);
      }
    }
    _changed();
    return p;
  }

  // ---- people --------------------------------------------------------------------------------------

  void upsertProfile(String name, CustomerProfile profile) {
    final key = name.trim();
    if (key.isEmpty) return;
    final cur = customerProfiles[key];
    if (cur == null) {
      customerProfiles[key] = profile;
    } else {
      cur.phone = profile.phone ?? cur.phone;
      cur.email = profile.email ?? cur.email;
      cur.address = profile.address ?? cur.address;
      cur.notes = profile.notes ?? cur.notes;
    }
    _changed();
  }

  /// Adds or updates an employee / supplier (same role + name = the same person).
  void upsertPerson(RolePerson person) {
    final i = roster.indexWhere((e) => e.role == person.role && e.name == person.name);
    if (i < 0) {
      roster.add(person);
    } else {
      roster[i] = person;
    }
    _changed();
  }

  void removePerson(AccountRole role, String name) {
    roster.removeWhere((e) => e.role == role && e.name == name);
    _changed();
  }

  List<RolePerson> get employees =>
      roster.where((e) => e.role == AccountRole.employee).toList()..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  RolePerson? personOf(AccountRole role, String name) => roster.where((e) => e.role == role && e.name == name).firstOrNull;

  /// The sellers the shop buys from: everyone in past purchases plus the suppliers the admin listed, most bought from first.
  List<SupplierRow> get suppliers {
    final map = <String, SupplierRow>{};
    for (final p in purchases) {
      final n = p.supplier.trim();
      if (n.isEmpty) continue;
      final cur = map.putIfAbsent(n, () => SupplierRow(n));
      cur.purchases += 1;
      cur.total += p.total;
      if (cur.lastDate == null || DateTime.parse(p.date).isAfter(DateTime.parse(cur.lastDate!))) cur.lastDate = p.date;
    }
    for (final e in roster.where((e) => e.role == AccountRole.supplier)) {
      map.putIfAbsent(e.name, () => SupplierRow(e.name));
    }
    for (final r in map.values) {
      r.person = personOf(AccountRole.supplier, r.name);
    }
    return map.values.toList()..sort((a, b) => b.total != a.total ? b.total.compareTo(a.total) : a.name.compareTo(b.name));
  }

  /// Names of the people the account already knows (past entries and saved profiles), sorted.
  List<String> get customerNames {
    final set = <String>{};
    for (final s in sales) {
      final n = s.customer.trim();
      if (n.isNotEmpty && n.toLowerCase() != 'unknown') set.add(n);
    }
    for (final n in customerProfiles.keys) {
      final t = n.trim();
      if (t.isNotEmpty && t.toLowerCase() != 'unknown') set.add(t);
    }
    return set.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  List<CustomerRow> get customers {
    final map = <String, CustomerRow>{};
    for (final s in sales) {
      final key = s.customer.isEmpty ? 'Walk-in' : s.customer;
      final cur = map.putIfAbsent(key, () => CustomerRow(key));
      cur.purchases += 1;
      cur.totalBilled += s.total;
      cur.paid += s.paid;
      if (s.outstanding > 0) cur.due += s.outstanding;
      if (cur.lastPurchase == null || DateTime.parse(s.date).isAfter(DateTime.parse(cur.lastPurchase!))) cur.lastPurchase = s.date;
    }
    for (final d in dues) {
      final key = d.customer.isEmpty ? 'Walk-in' : d.customer;
      final cur = map.putIfAbsent(key, () => CustomerRow(key));
      cur.dueEntries += 1;
      cur.totalBilled += d.total;
      cur.due += d.total;
      if (cur.lastPurchase == null || DateTime.parse(d.date).isAfter(DateTime.parse(cur.lastPurchase!))) cur.lastPurchase = d.date;
    }
    for (final name in customerProfiles.keys) {
      final key = name.trim();
      if (key.isNotEmpty) map.putIfAbsent(key, () => CustomerRow(key));
    }
    final list = map.values.toList()..sort((a, b) => b.totalBilled.compareTo(a.totalBilled));
    return list;
  }

  /// Money owed per person, for the payment form (people with nothing owed included).
  Map<String, double> get dueByCustomer {
    final map = <String, double>{};
    for (final n in customerProfiles.keys) {
      if (n.trim().isNotEmpty) map[n.trim()] = 0;
    }
    for (final s in sales) {
      final k = s.customer.trim();
      if (k.isEmpty || k.toLowerCase() == 'unknown') continue;
      map[k] = (map[k] ?? 0) + s.outstanding;
    }
    for (final d in dues) {
      final k = d.customer.trim();
      if (k.isEmpty) continue;
      map[k] = (map[k] ?? 0) + d.total;
    }
    return map;
  }

  /// A payment received from a person: oldest debts first, across partly paid sales and standalone dues.
  /// Returns the amount that was applied.
  double applyCustomerPayment(String customer, double amount, {String? note}) {
    final target = customer.isEmpty ? 'Walk-in' : customer;
    var remaining = round2(amount);
    if (remaining <= 0) return 0;

    final buckets = <({String kind, String date, String id, double outstanding, double paid})>[];
    for (final s in sales) {
      if ((s.customer.isEmpty ? 'Walk-in' : s.customer) != target) continue;
      if (s.outstanding <= 0) continue;
      buckets.add((kind: 'sale', date: s.date, id: s.id, outstanding: s.outstanding, paid: s.paid));
    }
    for (final d in dues) {
      if ((d.customer.isEmpty ? 'Walk-in' : d.customer) != target) continue;
      if (d.total <= 0) continue;
      buckets.add((kind: 'due', date: d.date, id: d.id, outstanding: d.total, paid: 0));
    }
    buckets.sort((a, b) => DateTime.parse(a.date).compareTo(DateTime.parse(b.date)));

    final duePatches = <String, double>{};
    var allocatedToDues = 0.0;
    for (final b in buckets) {
      if (remaining <= 0) break;
      final take = min(b.outstanding, remaining);
      if (b.kind == 'sale') {
        sales.firstWhere((s) => s.id == b.id).amountPaid = round2(b.paid + take);
      } else {
        duePatches[b.id] = round2(b.outstanding - take);
        allocatedToDues = round2(allocatedToDues + take);
      }
      remaining = round2(remaining - take);
    }
    if (duePatches.isNotEmpty) {
      dues = dues.map((d) => duePatches.containsKey(d.id) ? (d..total = duePatches[d.id]!) : d).where((d) => d.total > 0).toList();
    }
    final applied = round2(amount - remaining);
    if (applied > 0) addPayment(customer: target, amount: applied, allocatedToDues: allocatedToDues, note: note);
    _changed();
    return applied;
  }

  void addPayment({required String customer, required double amount, double? allocatedToDues, String? note}) {
    payments = [
      PaymentEntry(
        id: newId(),
        date: DateTime.now().toUtc().toIso8601String(),
        customer: customer,
        amount: round2(amount),
        allocatedToDues: allocatedToDues == null ? null : round2(allocatedToDues),
        note: (note ?? '').trim().isEmpty ? null : note!.trim(),
      ),
      ...payments,
    ];
    _changed();
  }

  /// Removes everything on this device (log out + "clear") — the cloud copy is untouched.
  void clearLocal() {
    products = [];
    sales = [];
    purchases = [];
    dues = [];
    payments = [];
    customerProfiles = {};
    _changed();
  }
}
