/// The service menu of a gents salon / gents parlour (ঘ্যাচাং): common services in Bangladesh with a usual price.
/// The prices are only starting points; the owner sets their own, which is stored as an ordinary [Product].
/// The twelve starting services of a salon account are in here under the same names, so they are not shown twice.
library;

import 'models.dart';

enum HairStyle { classic, kid, fade, undercut, crew, spike, pompadour, sidePart, long, straight, curly, bald }

enum BeardStyle { none, stubble, short, full, goatee, moustache }

enum SalonProp { none, scissors, wash, foam, razor, brush, cucumber, mask, sparkle, iron, hands, backHands, manicure, turban, thread, drops }

class SalonArtSpec {
  const SalonArtSpec({this.hair = HairStyle.classic, this.beard = BeardStyle.none, this.prop = SalonProp.none, this.hairColor = 0xFF2B2320, this.streak, this.photo});
  final HairStyle hair;
  final BeardStyle beard;
  final SalonProp prop;
  final int hairColor;

  /// Index into `salonPhotos`; the card shows the photo instead of the drawing.
  final int? photo;

  /// Colour of highlighted strands, if any.
  final int? streak;
}

class SalonService {
  const SalonService(this.name, this.price, this.art);
  final String name;
  final double price;
  final SalonArtSpec art;
}

class SalonCategory {
  const SalonCategory(this.name, this.emoji, this.services);
  final String name;
  final String emoji;
  final List<SalonService> services;
}

const salonMenu = <SalonCategory>[
  SalonCategory('চুল কাটা', '✂️', [
    SalonService('চুল কাটা / হেয়ারকাট', 120, SalonArtSpec(photo: 0)),
    SalonService('ফেড কাট', 150, SalonArtSpec(photo: 1)),
    SalonService('কার্লি হেয়ার কাট', 150, SalonArtSpec(photo: 2)),
    SalonService('সাইড পার্ট', 150, SalonArtSpec(photo: 3)),
    SalonService('স্পাইক কাট', 150, SalonArtSpec(photo: 4)),
    SalonService('আর্মি / ক্রু কাট', 100, SalonArtSpec(photo: 5)),
    SalonService('পম্পাডোর স্টাইল', 180, SalonArtSpec(photo: 6)),
    SalonService('টেক্সচার্ড ক্রপ', 150, SalonArtSpec(photo: 7)),
  ]),
  SalonCategory('দাড়ি ও শেভ', '🪒', [
    SalonService('ফুল বিয়ার্ড শেপ', 120, SalonArtSpec(photo: 8)),
    SalonService('ক্লিন শেভ (ফোম)', 80, SalonArtSpec(photo: 9)),
    SalonService('লং বিয়ার্ড স্টাইল', 150, SalonArtSpec(photo: 10)),
    SalonService('দাড়ি ট্রিম ও স্টাইলিশ শেপ', 80, SalonArtSpec(photo: 11)),
    SalonService('শর্ট বক্সড বিয়ার্ড', 100, SalonArtSpec(photo: 12)),
    SalonService('গোঁফ ও দাড়ি সেটিং', 100, SalonArtSpec(photo: 13)),
    SalonService('ফ্রেঞ্চ কাট', 80, SalonArtSpec(photo: 14)),
    SalonService('দাড়ি কাটা / শেভিং', 60, SalonArtSpec(photo: 15)),
  ]),
  SalonCategory('হেয়ার কালার', '🎨', [
    SalonService('ব্রাউন কালার', 400, SalonArtSpec(photo: 16)),
    SalonService('অ্যাশ গ্রে কালার', 800, SalonArtSpec(photo: 17)),
    SalonService('বারগান্ডি কালার', 500, SalonArtSpec(photo: 18)),
    SalonService('গোল্ডেন হাইলাইট', 600, SalonArtSpec(photo: 19)),
    SalonService('ব্লু কালার', 800, SalonArtSpec(photo: 20)),
    SalonService('চুল কালার / হেয়ার ডাই', 400, SalonArtSpec(photo: 21)),
    SalonService('অ্যাশ ব্রাউন হাইলাইট', 700, SalonArtSpec(photo: 22)),
    SalonService('পার্পল কালার', 800, SalonArtSpec(photo: 23)),
  ]),
  SalonCategory('হেয়ার স্ট্রেইট', '💇', [
    SalonService('হেয়ার স্ট্রেইট', 1200, SalonArtSpec(photo: 24)),
    SalonService('স্মুথেনিং', 1800, SalonArtSpec(photo: 25)),
    SalonService('রিবন্ডিং', 2000, SalonArtSpec(photo: 26)),
    SalonService('কেরাটিন ট্রিটমেন্ট', 2500, SalonArtSpec(photo: 27)),
    SalonService('পার্ম / কার্ল', 1500, SalonArtSpec(photo: 28)),
    SalonService('সফট কার্ল', 1200, SalonArtSpec(photo: 29)),
    SalonService('ওয়েভি কার্ল পার্ম', 1500, SalonArtSpec(photo: 30)),
    SalonService('টাইট কার্ল পার্ম', 1800, SalonArtSpec(photo: 31)),
  ]),
  SalonCategory('ফেশিয়াল', '🧖', [
    SalonService('ফেস ব্লিচ ও গ্লো প্যাক', 350, SalonArtSpec(photo: 32)),
    SalonService('ফেস স্ক্রাব ও ফোম ক্লিনজ', 250, SalonArtSpec(photo: 33)),
    SalonService('চারকোল মাস্ক', 300, SalonArtSpec(photo: 34)),
    SalonService('গোল্ড ফেসিয়াল ও স্ক্রাব', 800, SalonArtSpec(photo: 35)),
    SalonService('হারবাল ফেসিয়াল', 600, SalonArtSpec(photo: 36)),
    SalonService('ফেসিয়াল / স্কিন ক্লিনআপ', 500, SalonArtSpec(photo: 37)),
    SalonService('ব্ল্যাকহেড রিমুভ', 150, SalonArtSpec(photo: 38)),
    SalonService('হট টাওয়েল ক্লিনআপ', 150, SalonArtSpec(photo: 39)),
  ]),
  SalonCategory('ম্যাসাজ', '💆', [
    SalonService('হেড ম্যাসাজ', 150, SalonArtSpec(photo: 40)),
    SalonService('অয়েল হেড ম্যাসাজ', 200, SalonArtSpec(photo: 41)),
    SalonService('ঘাড় ও কাঁধ ম্যাসাজ', 200, SalonArtSpec(photo: 42)),
    SalonService('ফুল ব্যাক অয়েল ম্যাসাজ', 500, SalonArtSpec(photo: 43)),
    SalonService('পিঠ ম্যাসাজ', 300, SalonArtSpec(photo: 44)),
    SalonService('পা ম্যাসাজ', 300, SalonArtSpec(photo: 45)),
    SalonService('ফুট রিফ্লেক্সোলজি', 350, SalonArtSpec(photo: 46)),
    SalonService('হেড ও শোল্ডার ম্যাসাজ', 200, SalonArtSpec(photo: 47)),
  ]),
  SalonCategory('স্পেশাল', '⭐', [
    SalonService('হেয়ার স্পা ও ডিপ কন্ডিশনিং', 700, SalonArtSpec(hair: HairStyle.long, prop: SalonProp.wash)),
    SalonService('ম্যানিকিওর ও পেডিকিওর', 450, SalonArtSpec(prop: SalonProp.manicure)),
    SalonService('বর সাজ', 2500, SalonArtSpec(beard: BeardStyle.short, prop: SalonProp.turban)),
    SalonService('থ্রেডিং', 50, SalonArtSpec(hair: HairStyle.sidePart, prop: SalonProp.thread)),
  ]),
];

/// Starting services that are no longer offered. Accounts still hold them from signup, so they are not listed while
/// they keep the starting category (one the owner adds again, under a menu category, is).
const _retired = {'বাচ্চাদের চুল কাটা', 'হেয়ার ওয়াশ ও শ্যাম্পু'};

bool isRetiredService(Product p) => p.category == 'হেয়ারকেয়ার' && _retired.contains(p.name.trim());

bool isMenuService(String name) => salonMenu.any((c) => c.services.any((s) => _key(s.name) == _key(name)));

/// The tab for the owner's services that are in no menu category.
const ownServicesTab = 'আমার সেবা';

String _key(String s) => s.trim().toLowerCase();

/// One card of the grid: a menu service, the account's own service, or both (a menu service with the owner's price).
class SalonEntry {
  const SalonEntry(this.name, this.price, this.art, this.product);
  final String name;
  final double price;
  final SalonArtSpec art;
  final Product? product;
}

/// The cards of each tab, in order. [ownServicesTab] is only present when it has something.
/// [hidden] are the menu services the owner removed.
Map<String, List<SalonEntry>> salonTabs(List<Product> products, [Set<String> hidden = const {}]) {
  final byName = <String, Product>{for (final p in products.reversed) _key(p.name): p};
  final used = <String>{};
  final tabs = <String, List<SalonEntry>>{
    for (final c in salonMenu)
      c.name: [
        for (final s in c.services.where((s) => !hidden.contains(s.name)))
          () {
            final p = byName[_key(s.name)];
            if (p != null) used.add(p.id);
            return SalonEntry(s.name, p?.sellPrice ?? s.price, s.art, p);
          }(),
      ],
  };
  for (final p in products) {
    if (used.contains(p.id) || isRetiredService(p)) continue;
    final known = salonMenu.where((c) => c.name == p.category).firstOrNull;
    tabs.putIfAbsent(known?.name ?? ownServicesTab, () => []).add(SalonEntry(p.name, p.sellPrice, known?.services.first.art ?? const SalonArtSpec(prop: SalonProp.scissors), p));
  }
  return tabs;
}

/// The price of a service by name: the owner's own first, else the menu's.
double? salonPrice(String name, List<Product> products) {
  final k = _key(name);
  final own = products.where((p) => _key(p.name) == k).firstOrNull;
  if (own != null) return own.sellPrice;
  return salonMenu.expand((c) => c.services).where((s) => _key(s.name) == k).firstOrNull?.price;
}

List<String> salonServiceNames(Set<String> hidden) => [for (final c in salonMenu) for (final s in c.services) if (!hidden.contains(s.name)) s.name];
