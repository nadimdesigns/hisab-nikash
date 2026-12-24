// The catalog of the agriculture shop type (কৃষি পণ্য): seeds, fertilizer, pesticide, tools, feed and crops.
// Not generated: the web app has no such type. Same shape as the generated shop catalogs.
import 'catalog_data.dart';
import 'catalog_more.dart';
import 'models.dart';

TemplateItem _i(String cat, int n, String name, String unit, double cost, double sell, double stock, double reorder) =>
    TemplateItem(id: 'a-$cat-$n', name: name, category: cat, unit: unit, costPrice: cost, sellPrice: sell, initialStock: stock, reorderLevel: reorder);

final List<CatalogCategory> agricultureCatalog = [
  CatalogCategory('বীজ', [
    _i('বীজ', 1, 'ধান বীজ (ব্রি ধান-২৮)', 'kg', 62, 75, 100, 25),
    _i('বীজ', 2, 'ধান বীজ (ব্রি ধান-২৯)', 'kg', 64, 78, 100, 25),
    _i('বীজ', 3, 'গমের বীজ', 'kg', 58, 70, 80, 20),
    _i('বীজ', 4, 'ভুট্টা বীজ (হাইব্রিড)', 'kg', 380, 430, 40, 10),
    _i('বীজ', 5, 'সরিষা বীজ', 'kg', 130, 155, 40, 10),
    _i('বীজ', 6, 'টমেটো বীজ', 'packet', 60, 80, 50, 15),
    _i('বীজ', 7, 'লাউ বীজ', 'packet', 30, 45, 60, 15),
    _i('বীজ', 8, 'করলা বীজ', 'packet', 40, 55, 60, 15),
    _i('বীজ', 9, 'বেগুন বীজ', 'packet', 45, 60, 50, 15),
    _i('বীজ', 10, 'মরিচ বীজ', 'packet', 50, 70, 50, 15),
  ]),
  CatalogCategory('সার', [
    _i('সার', 1, 'ইউরিয়া সার', 'kg', 27, 30, 500, 100),
    _i('সার', 2, 'টিএসপি সার', 'kg', 26, 29, 300, 80),
    _i('সার', 3, 'এমওপি (পটাশ) সার', 'kg', 20, 23, 300, 80),
    _i('সার', 4, 'ডিএপি সার', 'kg', 21, 24, 300, 80),
    _i('সার', 5, 'জিপসাম সার', 'kg', 12, 15, 200, 50),
    _i('সার', 6, 'জিংক সালফেট', 'kg', 150, 180, 30, 8),
    _i('সার', 7, 'জৈব সার (কম্পোস্ট) ৫০ কেজি', 'bosta', 350, 420, 30, 8),
  ]),
  CatalogCategory('কীটনাশক ও ওষুধ', [
    _i('কীটনাশক ও ওষুধ', 1, 'ম্যালাথিয়ন ৫৭ ইসি (১০০ মিলি)', 'piece', 95, 120, 40, 10),
    _i('কীটনাশক ও ওষুধ', 2, 'সাইপারমেথ্রিন (১০০ মিলি)', 'piece', 110, 140, 40, 10),
    _i('কীটনাশক ও ওষুধ', 3, 'ছত্রাকনাশক (ম্যানকোজেব ১০০ গ্রাম)', 'packet', 70, 90, 40, 10),
    _i('কীটনাশক ও ওষুধ', 4, 'আগাছানাশক (১ লিটার)', 'piece', 480, 560, 20, 5),
    _i('কীটনাশক ও ওষুধ', 5, 'ফেরোমন ফাঁদ', 'piece', 45, 65, 60, 15),
  ]),
  CatalogCategory('কৃষি যন্ত্র ও সরঞ্জাম', [
    _i('কৃষি যন্ত্র ও সরঞ্জাম', 1, 'কোদাল', 'piece', 380, 450, 15, 4),
    _i('কৃষি যন্ত্র ও সরঞ্জাম', 2, 'কাস্তে', 'piece', 150, 190, 25, 6),
    _i('কৃষি যন্ত্র ও সরঞ্জাম', 3, 'স্প্রে মেশিন (১৬ লিটার)', 'piece', 1450, 1750, 8, 2),
    _i('কৃষি যন্ত্র ও সরঞ্জাম', 4, 'গামবুট (জোড়া)', 'piece', 550, 680, 12, 3),
    _i('কৃষি যন্ত্র ও সরঞ্জাম', 5, 'সেচের পাইপ (প্রতি মিটার)', 'piece', 60, 80, 100, 20),
  ]),
  CatalogCategory('পশু ও মাছের খাবার', [
    _i('পশু ও মাছের খাবার', 1, 'গরুর দানাদার খাদ্য (৫০ কেজি)', 'bosta', 1750, 1950, 20, 5),
    _i('পশু ও মাছের খাবার', 2, 'মুরগির ফিড (৫০ কেজি)', 'bosta', 2450, 2650, 20, 5),
    _i('পশু ও মাছের খাবার', 3, 'মাছের খাবার (৩০ কেজি)', 'bosta', 1650, 1850, 15, 4),
    _i('পশু ও মাছের খাবার', 4, 'গমের ভুসি', 'kg', 34, 40, 300, 60),
  ]),
  CatalogCategory('কৃষিজ ফসল', [
    _i('কৃষিজ ফসল', 1, 'ধান', 'kg', 31, 34, 500, 100),
    _i('কৃষিজ ফসল', 2, 'পাট', 'kg', 55, 62, 300, 60),
    _i('কৃষিজ ফসল', 3, 'আলু', 'kg', 24, 29, 400, 80),
    _i('কৃষিজ ফসল', 4, 'পেঁয়াজ', 'kg', 48, 58, 300, 60),
    _i('কৃষিজ ফসল', 5, 'ভুট্টা', 'kg', 28, 33, 300, 60),
  ]),
];

/// Item catalogs by account type: the generated shop catalogs plus the agriculture, wholesale and fashion ones.
final Map<String, List<CatalogCategory>> allCatalogs = {
  ...shopCatalog,
  'agriculture': agricultureCatalog,
  'wholesale': wholesaleCatalog,
  'fashion': fashionCatalog,
};

/// Three real starting products for a new shop account: the first item of the first three categories of its
/// shop type's catalog (so the stock page is not empty and shows items of that kind of shop).
List<TemplateItem> defaultProductsFor(String type) {
  final cats = allCatalogs[type] ?? allCatalogs['other'] ?? const <CatalogCategory>[];
  final out = <TemplateItem>[];
  for (final c in cats) {
    if (c.items.isEmpty) continue;
    out.add(c.items.first);
    if (out.length == 3) break;
  }
  return out;
}
