// Catalogs of two shop types of the shop app: পাইকারি বাজার (`wholesale`) and ফ্যাশন / কসমেটিকস (`fashion`).
// Not generated: the web app has no such types (they replaced কাঁচা বাজার and টি স্টোর in the type picker; accounts that
// already have the old types keep them). Same shape as the generated shop catalogs. A new account starts with the first
// item of the first three categories (`defaultProductsFor`), so the first items are the typical ones.
import 'catalog_data.dart';
import 'models.dart';

TemplateItem _w(String cat, int n, String name, String unit, double cost, double sell, double stock, double reorder) =>
    TemplateItem(id: 'w-$cat-$n', name: name, category: cat, unit: unit, costPrice: cost, sellPrice: sell, initialStock: stock, reorderLevel: reorder);

TemplateItem _f(String cat, int n, String name, String unit, double cost, double sell, double stock, double reorder) =>
    TemplateItem(id: 'f-$cat-$n', name: name, category: cat, unit: unit, costPrice: cost, sellPrice: sell, initialStock: stock, reorderLevel: reorder);

TemplateItem _c(int n, String name, String unit, double cost, double sell, double stock, double reorder) =>
    TemplateItem(id: 'c-clothing-$n', name: name, category: 'Clothing', unit: unit, costPrice: cost, sellPrice: sell, initialStock: stock, reorderLevel: reorder);

/// Clothing tab shown first in the Dokandar catalog sheet so clothing products appear as a 2-column grid.
final CatalogCategory clothingCategory = CatalogCategory('Clothing', [
  _c(1, 'টি-শার্ট', 'piece', 280, 420, 40, 10),
  _c(2, 'শার্ট (ফরমাল)', 'piece', 550, 850, 25, 6),
  _c(3, 'জিন্স প্যান্ট', 'piece', 850, 1250, 25, 6),
  _c(4, 'গ্যাবার্ডিন প্যান্ট', 'piece', 700, 1050, 20, 5),
  _c(5, 'পাঞ্জাবি', 'piece', 700, 1050, 20, 5),
  _c(6, 'থ্রি-পিস (আনস্টিচড)', 'piece', 1100, 1500, 20, 5),
  _c(7, 'শাড়ি', 'piece', 900, 1300, 20, 5),
  _c(8, 'ওড়না', 'piece', 200, 320, 30, 8),
  _c(9, 'বোরকা', 'piece', 1300, 1800, 12, 3),
  _c(10, 'বাচ্চাদের জামা', 'piece', 250, 380, 30, 8),
  _c(11, 'হুডি / জ্যাকেট', 'piece', 950, 1450, 15, 4),
  _c(12, 'লুঙ্গি', 'piece', 350, 520, 30, 8),
  // Gents undergarments
  _c(13, 'গেঞ্জি (স্যান্ডো / হাফ হাতা)', 'piece', 140, 220, 40, 10),
  _c(14, 'জেন্টস বক্সার / আন্ডারওয়্যার', 'piece', 150, 240, 40, 10),
  _c(15, 'জেন্টস ব্রিফ', 'piece', 100, 160, 40, 10),
  _c(16, 'জেন্টস মোজা (জোড়া)', 'piece', 60, 100, 50, 12),
  // Ladies undergarments
  _c(17, 'লেডিস ব্রা', 'piece', 200, 320, 30, 8),
  _c(18, 'লেডিস প্যান্টি', 'piece', 90, 150, 40, 10),
  _c(19, 'পেটিকোট', 'piece', 160, 250, 30, 8),
  _c(20, 'লেডিস ক্যামিসোল / ইননার', 'piece', 130, 210, 30, 8),
  _c(21, 'টাইটস / লেগিংস', 'piece', 180, 280, 30, 8),
]);

/// পাইকারি বাজার: bulk sacks, cartons and drums sold to other shops.
final List<CatalogCategory> wholesaleCatalog = [
  CatalogCategory('চাল, ডাল ও আটা', [
    _w('চাল, ডাল ও আটা', 1, 'মিনিকেট চাল (৫০ কেজি বস্তা)', 'bosta', 3150, 3300, 30, 8),
    _w('চাল, ডাল ও আটা', 2, 'নাজিরশাইল চাল (৫০ কেজি বস্তা)', 'bosta', 3450, 3600, 20, 6),
    _w('চাল, ডাল ও আটা', 3, 'স্বর্ণা চাল (৫০ কেজি বস্তা)', 'bosta', 2650, 2780, 30, 8),
    _w('চাল, ডাল ও আটা', 4, 'মসুর ডাল (৫০ কেজি বস্তা)', 'bosta', 5600, 5850, 15, 4),
    _w('চাল, ডাল ও আটা', 5, 'ছোলা (৫০ কেজি বস্তা)', 'bosta', 4900, 5150, 15, 4),
    _w('চাল, ডাল ও আটা', 6, 'আটা (৫০ কেজি বস্তা)', 'bosta', 2450, 2570, 20, 5),
    _w('চাল, ডাল ও আটা', 7, 'ময়দা (৫০ কেজি বস্তা)', 'bosta', 2700, 2830, 20, 5),
  ]),
  CatalogCategory('তেল, চিনি ও মসলা', [
    _w('তেল, চিনি ও মসলা', 1, 'সয়াবিন তেল (৫ লিটার বোতল, কার্টন)', 'packet', 3480, 3640, 20, 5),
    _w('তেল, চিনি ও মসলা', 2, 'চিনি (৫০ কেজি বস্তা)', 'bosta', 6600, 6900, 15, 4),
    _w('তেল, চিনি ও মসলা', 3, 'লবণ (৫০ কেজি বস্তা)', 'bosta', 1000, 1100, 10, 3),
    _w('তেল, চিনি ও মসলা', 4, 'সরিষার তেল (লিটার)', 'litre', 195, 215, 200, 50),
    _w('তেল, চিনি ও মসলা', 5, 'হলুদ গুঁড়া', 'kg', 230, 270, 60, 15),
    _w('তেল, চিনি ও মসলা', 6, 'শুকনা মরিচ', 'kg', 320, 370, 60, 15),
    _w('তেল, চিনি ও মসলা', 7, 'জিরা', 'kg', 620, 700, 40, 10),
  ]),
  CatalogCategory('পেঁয়াজ, আলু ও রসুন', [
    _w('পেঁয়াজ, আলু ও রসুন', 1, 'দেশি পেঁয়াজ (৫০ কেজি বস্তা)', 'bosta', 3000, 3300, 20, 5),
    _w('পেঁয়াজ, আলু ও রসুন', 2, 'আলু (৫০ কেজি বস্তা)', 'bosta', 1100, 1250, 40, 10),
    _w('পেঁয়াজ, আলু ও রসুন', 3, 'রসুন (দেশি)', 'kg', 150, 180, 100, 25),
    _w('পেঁয়াজ, আলু ও রসুন', 4, 'আদা', 'kg', 190, 220, 80, 20),
    _w('পেঁয়াজ, আলু ও রসুন', 5, 'শুকনা মরিচ (বস্তা ২০ কেজি)', 'bosta', 6200, 6800, 8, 2),
  ]),
  CatalogCategory('প্যাকেটজাত পণ্য (কার্টন)', [
    _w('প্যাকেটজাত পণ্য (কার্টন)', 1, 'নুডলস (কার্টন)', 'packet', 780, 840, 25, 6),
    _w('প্যাকেটজাত পণ্য (কার্টন)', 2, 'বিস্কুট (কার্টন)', 'packet', 900, 980, 25, 6),
    _w('প্যাকেটজাত পণ্য (কার্টন)', 3, 'সাবান (কার্টন)', 'packet', 1500, 1620, 20, 5),
    _w('প্যাকেটজাত পণ্য (কার্টন)', 4, 'গুঁড়া সাবান (কার্টন)', 'packet', 1800, 1950, 15, 4),
    _w('প্যাকেটজাত পণ্য (কার্টন)', 5, 'চা পাতা (কার্টন)', 'packet', 2900, 3100, 15, 4),
    _w('প্যাকেটজাত পণ্য (কার্টন)', 6, 'ডিম (ডজন)', 'dozen', 128, 140, 100, 30),
  ]),
];

/// ফ্যাশন / কসমেটিকস: makeup and skin care, clothes and accessories.
final List<CatalogCategory> fashionCatalog = [
  CatalogCategory('কসমেটিকস', [
    _f('কসমেটিকস', 1, 'ফেসওয়াশ', 'piece', 170, 230, 30, 8),
    _f('কসমেটিকস', 2, 'লিপস্টিক', 'piece', 150, 230, 30, 8),
    _f('কসমেটিকস', 3, 'কাজল', 'piece', 60, 100, 40, 10),
    _f('কসমেটিকস', 4, 'নেইল পলিশ', 'piece', 55, 90, 40, 10),
    _f('কসমেটিকস', 5, 'ফাউন্ডেশন', 'piece', 380, 520, 15, 4),
    _f('কসমেটিকস', 6, 'ফেস পাউডার', 'piece', 140, 200, 25, 6),
    _f('কসমেটিকস', 7, 'মেকআপ ব্রাশ সেট', 'piece', 250, 380, 15, 4),
  ]),
  CatalogCategory('স্কিন ও হেয়ার কেয়ার', [
    _f('স্কিন ও হেয়ার কেয়ার', 1, 'শ্যাম্পু (বোতল)', 'piece', 260, 330, 30, 8),
    _f('স্কিন ও হেয়ার কেয়ার', 2, 'ফেয়ারনেস ক্রিম', 'piece', 120, 170, 40, 10),
    _f('স্কিন ও হেয়ার কেয়ার', 3, 'বডি লোশন', 'piece', 210, 290, 30, 8),
    _f('স্কিন ও হেয়ার কেয়ার', 4, 'সানস্ক্রিন', 'piece', 320, 450, 20, 5),
    _f('স্কিন ও হেয়ার কেয়ার', 5, 'হেয়ার অয়েল', 'piece', 95, 130, 40, 10),
    _f('স্কিন ও হেয়ার কেয়ার', 6, 'সাবান', 'piece', 38, 50, 100, 25),
    _f('স্কিন ও হেয়ার কেয়ার', 7, 'বডি স্প্রে / পারফিউম', 'piece', 190, 280, 25, 6),
  ]),
  CatalogCategory('পোশাক', [
    _f('পোশাক', 1, 'থ্রি-পিস (আনস্টিচড)', 'piece', 1100, 1500, 20, 5),
    _f('পোশাক', 2, 'শাড়ি', 'piece', 900, 1300, 20, 5),
    _f('পোশাক', 3, 'পাঞ্জাবি', 'piece', 700, 1050, 20, 5),
    _f('পোশাক', 4, 'টি-শার্ট', 'piece', 280, 420, 40, 10),
    _f('পোশাক', 5, 'ওড়না', 'piece', 200, 320, 30, 8),
    _f('পোশাক', 6, 'বোরকা', 'piece', 1300, 1800, 12, 3),
    _f('পোশাক', 7, 'বাচ্চাদের জামা', 'piece', 250, 380, 30, 8),
  ]),
  CatalogCategory('এক্সেসরিজ', [
    _f('এক্সেসরিজ', 1, 'চুড়ি (ডজন)', 'dozen', 120, 190, 40, 10),
    _f('এক্সেসরিজ', 2, 'চুলের ক্লিপ ও ব্যান্ড (ডজন)', 'dozen', 60, 110, 50, 12),
    _f('এক্সেসরিজ', 3, 'ভ্যানিটি ব্যাগ', 'piece', 380, 580, 20, 5),
    _f('এক্সেসরিজ', 4, 'কানের দুল', 'piece', 60, 120, 60, 15),
    _f('এক্সেসরিজ', 5, 'হাতঘড়ি', 'piece', 450, 700, 15, 4),
    _f('এক্সেসরিজ', 6, 'স্যান্ডেল', 'piece', 320, 480, 25, 6),
  ]),
];
