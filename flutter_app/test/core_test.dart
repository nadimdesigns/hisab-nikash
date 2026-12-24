import 'package:flutter_test/flutter_test.dart';
import 'package:hisabnikash/core/catalog_agri.dart';
import 'package:hisabnikash/core/auth.dart';
import 'package:hisabnikash/core/flavor.dart';
import 'package:hisabnikash/core/format.dart';
import 'package:hisabnikash/core/models.dart';
import 'package:hisabnikash/core/profiles.dart';
import 'package:hisabnikash/core/roles.dart';
import 'package:hisabnikash/core/store.dart';
import 'package:hisabnikash/core/sync_core.dart';
import 'package:hisabnikash/core/txns.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ShopStore> newStore(String type) async {
  SharedPreferences.setMockInitialValues({});
  final s = ShopStore(await SharedPreferences.getInstance());
  s.seedNewAccount('u1', type, const []);
  return s;
}

void main() {
  group('format', () {
    test('Bengali digits, lakh grouping and currency', () {
      expect(toBengaliDigits('0123456789'), '০১২৩৪৫৬৭৮৯');
      expect(currency(1234567), '৳১২,৩৪,৫৬৭');
      expect(currency(10.2), '৳১১');
      expect(currencyCompact(250000), '৳২.৫ লাখ');
    });
  });

  group('models', () {
    test('stableJson sorts keys and prints whole doubles as ints', () {
      expect(stableJson({'b': 1.0, 'a': [2.0, 'x']}), '{"a":[2,"x"],"b":1}');
    });
    test('a sale keeps fields it does not know (web compatibility)', () {
      final j = {'id': 's1', 'date': '2026-01-01T00:00:00Z', 'customer': 'রহিম', 'items': [], 'total': 100, 'cost': 40, 'future': 'x'};
      final s = Sale.fromJson(j);
      expect(s.toJson()['future'], 'x');
      expect(stableJson(s.toJson()), stableJson(j));
    });
    test('credit sale outstanding', () {
      final s = Sale(id: 'a', date: 'd', customer: 'c', items: [], total: 100, cost: 0, saleType: 'credit', amountPaid: 30);
      expect(s.outstanding, 70);
      expect(s.status, PaymentStatus.partial);
    });
  });

  group('flavors', () {
    test('four apps, each with its own table, push function and account type', () {
      expect(flavors.keys, ['dokan', 'samity', 'ayobyay', 'norsundor']);
      expect(flavors.values.map((f) => f.table).toSet().length, 4);
      expect(flavors.values.map((f) => f.pushRpc).toSet().length, 4);
      expect(flavors['dokan']!.table, 'hisab_nikash_records');
      expect(flavors['dokan']!.isShop, isTrue);
      expect({for (final f in flavors.values.where((f) => !f.isShop)) f.id: f.fixedType}, {'samity': 'samity', 'ayobyay': 'personal', 'norsundor': 'salon'});
      expect(flavors.containsKey('betanboi'), isFalse, reason: 'বেতন বই lives in nadimdesigns/beton-boi');
    });
    test('the default build is the shop app', () => expect(flavor.id, 'dokan'));
  });

  group('agriculture type', () {
    test('is a shop type with its own catalog', () {
      expect(profileKeyFor('agriculture'), ProfileKey.retail);
      expect(isRetailShopType('agriculture'), isTrue);
      expect(shopTypes.any((t) => t.id == 'agriculture' && t.title == 'কৃষি পণ্য'), isTrue);
      expect(allCatalogs['agriculture']!.map((c) => c.category), containsAll(['বীজ', 'সার', 'কীটনাশক ও ওষুধ']));
      expect(allCatalogs['agriculture']!.expand((c) => c.items).every((t) => units.any((u) => u.code == t.unit)), isTrue);
    });
  });

  group('shop types', () {
    test('the picker offers পাইকারি বাজার and ফ্যাশন / কসমেটিকস instead of কাঁচা বাজার and টি স্টোর', () {
      expect(shopTypes.map((t) => t.id), ['grocery', 'pharmacy', 'wholesale', 'fashion', 'agriculture', 'other']);
      expect(shopTypes.firstWhere((t) => t.id == 'wholesale').title, 'পাইকারি বাজার');
      expect(shopTypes.firstWhere((t) => t.id == 'fashion').title, 'ফ্যাশন / কসমেটিকস');
      for (final t in shopTypes) {
        expect(t.emoji, isNotEmpty);
      }
    });

    test('accounts that already have the old types keep working as shops, with their old names', () {
      for (final t in ['tea_stall', 'raw_market', 'wholesale', 'fashion']) {
        expect(isRetailShopType(t), isTrue, reason: t);
        expect(isKnownShopType(t), isTrue, reason: t);
        expect(validShopTypes.contains(t), isTrue, reason: t);
        expect(profileKeyFor(t), ProfileKey.retail);
      }
      expect(typeTitle('tea_stall'), 'টি স্টোর');
      expect(typeTitle('raw_market'), 'কাঁচা বাজার');
      expect(typeTitle('wholesale'), 'পাইকারি বাজার');
      expect(allCatalogs['tea_stall'], isNotEmpty);
      expect(allCatalogs['raw_market'], isNotEmpty);
    });

    for (final type in ['wholesale', 'fashion']) {
      test('$type has its own catalog with real starting products', () async {
        final cats = allCatalogs[type]!;
        expect(cats.length, greaterThanOrEqualTo(4));
        final ids = <String>{};
        for (final c in cats) {
          expect(c.items.length, greaterThanOrEqualTo(5), reason: c.category);
          for (final i in c.items) {
            expect(ids.add(i.id), isTrue, reason: 'duplicate id ${i.id}');
            expect(i.category, c.category);
            expect(units.any((u) => u.code == i.unit), isTrue, reason: '${i.name}: ${i.unit}');
            expect(i.sellPrice, greaterThan(i.costPrice), reason: i.name);
          }
        }
        final start = defaultProductsFor(type);
        expect(start.length, 3);
        expect(start.map((e) => e.category).toSet().length, 3, reason: 'one item from each of the first three categories');
        final s = await newStore(type);
        s.seedNewAccount('u2', type, start);
        expect(s.products.map((p) => p.name).toSet(), start.map((e) => e.name).toSet());
      });
    }
  });

  group('profiles', () {
    test('every shop type is a plain shop; others have their own words', () {
      for (final t in ['grocery', 'pharmacy', 'tea_stall', 'raw_market', 'other', null, 'weird']) {
        expect(profileKeyFor(t), ProfileKey.retail);
      }
      expect(profileKeyFor('samity'), ProfileKey.samity);
      expect(profileFor('personal').peopleLabel, 'সঞ্চয়');
      expect(profileFor('education').customerWord, 'শিক্ষার্থী');
    });

    test('the shop app calls its customers সদস্য; salons keep কাস্টমার', () {
      expect(profileFor('grocery').peopleLabel, 'সদস্য');
      expect(profileFor('grocery').customerWord, 'সদস্য');
      expect(profileFor('salon').customerWord, 'কাস্টমার');
    });
  });

  group('roles', () {
    test('four roles; the three listed ones are the people tabs', () {
      expect(AccountRole.values.map((r) => r.label), ['অ্যাডমিন', 'সদস্য', 'কর্মচারী', 'সরবরাহকারী']);
      expect(AccountRole.listed, [AccountRole.customer, AccountRole.employee, AccountRole.supplier]);
    });

    test('employees and suppliers are listed, edited, removed and kept across a reload', () async {
      final s = await newStore('grocery');
      s.upsertPerson(RolePerson(role: AccountRole.employee, name: 'রফিক', phone: '01711111111', title: 'সেলসম্যান'));
      s.upsertPerson(RolePerson(role: AccountRole.supplier, name: 'করিম ট্রেডার্স', title: 'করিম কোম্পানি'));
      s.upsertPerson(RolePerson(role: AccountRole.employee, name: 'রফিক', phone: '01722222222'));
      expect(s.employees.length, 1);
      expect(s.employees.first.phone, '01722222222');
      expect(s.customers.where((c) => c.name == 'রফিক'), isEmpty, reason: 'an employee is not a customer');
      expect(s.customerProfiles, isEmpty);
      final again = ShopStore(await SharedPreferences.getInstance())..load('u1');
      expect(again.roster.map((e) => '${e.role.id}:${e.name}').toSet(), {'employee:রফিক', 'supplier:করিম ট্রেডার্স'});
      s.removePerson(AccountRole.employee, 'রফিক');
      expect(s.employees, isEmpty);
    });

    test('suppliers include everyone bought from, with what was bought', () async {
      final s = await newStore('grocery');
      s.recordPurchase(supplier: 'আলম', items: [PurchaseItem(productId: 'entry:x', name: 'চাল', qty: 2, unitCost: 100)]);
      s.recordPurchase(supplier: 'আলম', items: [PurchaseItem(productId: 'entry:y', name: 'ডাল', qty: 1, unitCost: 50)]);
      s.upsertPerson(RolePerson(role: AccountRole.supplier, name: 'নতুন সরবরাহকারী'));
      final rows = s.suppliers;
      expect(rows.map((r) => r.name), ['আলম', 'নতুন সরবরাহকারী']);
      expect(rows.first.purchases, 2);
      expect(rows.first.total, 250);
      expect(rows.last.purchases, 0);
    });

    test('a person record keeps fields it does not know and rejects other roles', () {
      final p = RolePerson.fromJson({'role': 'employee', 'name': 'সুমন', 'future': 1})!;
      expect(p.toJson()['future'], 1);
      expect(p.recordId, 'person:employee:সুমন');
      expect(RolePerson.fromJson({'role': 'customer', 'name': 'x'}), isNull);
      expect(RolePerson.fromJson({'role': 'supplier', 'name': ' '}), isNull);
    });
  });

  group('sync core', () {
    test('local edits are stamped, pushed and marked', () {
      final r = stampLocal(SyncMeta(), {'products:p1': '{"id":"p1"}'}, 100);
      final rows = dirtyRows(r.meta);
      expect(rows.single.id, 'p1');
      final done = markPushed(r.meta, rows);
      expect(dirtyRows(done), isEmpty);
    });

    test('a deleted record becomes a tombstone', () {
      var m = markPushed(stampLocal(SyncMeta(), {'sales:s1': '{}'}, 1).meta, dirtyRows(stampLocal(SyncMeta(), {'sales:s1': '{}'}, 1).meta));
      m = stampLocal(m, {}, 2).meta;
      final row = dirtyRows(m).single;
      expect(row.deleted, isTrue);
      expect(row.ts, 2);
    });

    test('newer remote edit wins, older is ignored, equal time takes the cloud', () {
      final m = SyncMeta(records: {'sales:s1': Tracked(ts: 10, json: '{"a":1}', deleted: false, dirty: false)});
      final live = {'sales:s1': '{"a":1}'};
      final newer = applyRemote(m, live, [RemoteRow(coll: 'sales', id: 's1', data: {'a': 2}, deleted: false, ts: 20)]);
      expect(newer.live['sales:s1'], '{"a":2}');
      expect(newer.changed, {'sales'});
      final older = applyRemote(m, live, [RemoteRow(coll: 'sales', id: 's1', data: {'a': 3}, deleted: false, ts: 5)]);
      expect(older.live['sales:s1'], '{"a":1}');
      final gone = applyRemote(m, live, [RemoteRow(coll: 'sales', id: 's1', data: null, deleted: true, ts: 30)]);
      expect(gone.live.containsKey('sales:s1'), isFalse);
    });

    test('losing most records at once is not treated as a delete', () {
      final records = {for (var i = 0; i < 8; i++) 'products:p$i': Tracked(ts: 1, json: '{}', deleted: false, dirty: false)};
      final r = stampLocal(SyncMeta(records: records), {}, 5);
      expect(r.suspicious, ['products']);
      expect(dirtyRows(r.meta), isEmpty);
    });

    test('marks from another project are all uploaded again', () {
      final m = SyncMeta(project: 'old', cursor: 'x', records: {'sales:s1': Tracked(ts: 1, json: '{}', deleted: false, dirty: false)});
      final a = adoptMeta(m, 'new');
      expect(a.cursor, isNull);
      expect(dirtyRows(a), hasLength(1));
    });
  });

  group('store', () {
    test('payment settles the oldest debt first', () async {
      final s = await newStore('grocery');
      s.products = [Product(id: 'p', name: 'চাল', stock: 100, sellPrice: 10)];
      s.sales = [
        Sale(id: 'new', date: '2026-02-01T00:00:00Z', customer: 'রহিম', items: [], total: 100, cost: 0, saleType: 'credit', amountPaid: 0),
        Sale(id: 'old', date: '2026-01-01T00:00:00Z', customer: 'রহিম', items: [], total: 60, cost: 0, saleType: 'credit', amountPaid: 0),
      ];
      final applied = s.applyCustomerPayment('রহিম', 80);
      expect(applied, 80);
      expect(s.sales.firstWhere((x) => x.id == 'old').outstanding, 0);
      expect(s.sales.firstWhere((x) => x.id == 'new').outstanding, 80);
      expect(s.payments.single.amount, 80);
    });

    test('shops take stock, other account types do not', () async {
      final shop = await newStore('grocery');
      shop.products = [Product(id: 'p', name: 'চাল', stock: 2, sellPrice: 10)];
      final item = SaleItem(productId: 'p', name: 'চাল', qty: 3, unitPrice: 10);
      expect(shop.recordSale(customer: 'x', items: [item]), isNull);
      final personal = await newStore('personal');
      final sale = personal.recordSale(customer: 'অজানা', items: [SaleItem(productId: 'entry:বেতন', name: 'বেতন', qty: 1, unitPrice: 500)]);
      expect(sale, isNotNull);
    });

    test('personal savings = income - expenses', () async {
      final s = await newStore('personal');
      s.recordSale(customer: 'অজানা', items: [SaleItem(productId: 'entry:বেতন', name: 'বেতন', qty: 1, unitPrice: 1000)]);
      s.recordPurchase(supplier: 'বাজার', items: [PurchaseItem(productId: 'entry:বাজার', name: 'বাজার', qty: 1, unitCost: 300)]);
      expect(savingsOf(s.sales, s.purchases).savings, 700);
    });
  });
}
