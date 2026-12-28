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

  /// Index into `salonHaircutPhotos`; the card shows the photo instead of the drawing.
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
    SalonService('দাড়ি কাটা / শেভিং', 60, SalonArtSpec(prop: SalonProp.razor, beard: BeardStyle.stubble)),
    SalonService('ক্লিন শেভ (ফোম)', 80, SalonArtSpec(prop: SalonProp.foam)),
    SalonService('দাড়ি ট্রিম ও স্টাইলিশ শেপ', 80, SalonArtSpec(hair: HairStyle.sidePart, beard: BeardStyle.short)),
    SalonService('ফুল বিয়ার্ড শেপ', 120, SalonArtSpec(hair: HairStyle.fade, beard: BeardStyle.full)),
    SalonService('ফ্রেঞ্চ কাট', 80, SalonArtSpec(beard: BeardStyle.goatee)),
    SalonService('গোঁফ ছাঁটা', 40, SalonArtSpec(beard: BeardStyle.moustache)),
  ]),
  SalonCategory('হেয়ার কালার', '🎨', [
    SalonService('চুল কালার / হেয়ার ডাই', 400, SalonArtSpec(prop: SalonProp.brush, hairColor: 0xFF5A3825)),
    SalonService('কালো কালার', 200, SalonArtSpec(hair: HairStyle.sidePart, hairColor: 0xFF0E0C10, prop: SalonProp.brush)),
    SalonService('ব্রাউন কালার', 400, SalonArtSpec(hair: HairStyle.pompadour, hairColor: 0xFF8B5A2B)),
    SalonService('বারগান্ডি কালার', 500, SalonArtSpec(hair: HairStyle.spike, hairColor: 0xFF7B1E3B)),
    SalonService('গোল্ডেন হাইলাইট', 600, SalonArtSpec(hair: HairStyle.pompadour, streak: 0xFFF2C14E)),
    SalonService('দাড়ি কালার', 150, SalonArtSpec(beard: BeardStyle.full, hairColor: 0xFF6B3A20, prop: SalonProp.brush)),
  ]),
  SalonCategory('হেয়ার স্ট্রেইট', '💇', [
    SalonService('হেয়ার স্ট্রেইট', 1200, SalonArtSpec(hair: HairStyle.straight, prop: SalonProp.iron)),
    SalonService('রিবন্ডিং', 2000, SalonArtSpec(hair: HairStyle.long, prop: SalonProp.iron)),
    SalonService('কেরাটিন ট্রিটমেন্ট', 2500, SalonArtSpec(hair: HairStyle.straight, prop: SalonProp.drops, hairColor: 0xFF3A2A20)),
    SalonService('স্মুথেনিং', 1800, SalonArtSpec(hair: HairStyle.long, prop: SalonProp.sparkle)),
    SalonService('পার্ম / কার্ল', 1500, SalonArtSpec(hair: HairStyle.curly)),
  ]),
  SalonCategory('ফেশিয়াল', '🧖', [
    SalonService('ফেসিয়াল / স্কিন ক্লিনআপ', 500, SalonArtSpec(prop: SalonProp.cucumber)),
    SalonService('গোল্ড ফেসিয়াল ও স্ক্রাব', 800, SalonArtSpec(prop: SalonProp.mask, streak: 0xFFF2C14E)),
    SalonService('ফ্রুট ফেসিয়াল', 600, SalonArtSpec(prop: SalonProp.mask, streak: 0xFFFF9C7A)),
    SalonService('চারকোল মাস্ক', 300, SalonArtSpec(prop: SalonProp.mask, streak: 0xFF3D434B)),
    SalonService('ফেস ব্লিচ ও গ্লো প্যাক', 350, SalonArtSpec(prop: SalonProp.sparkle)),
    SalonService('ব্ল্যাকহেড রিমুভ', 150, SalonArtSpec(hair: HairStyle.crew, prop: SalonProp.drops)),
  ]),
  SalonCategory('ম্যাসাজ', '💆', [
    SalonService('হেড ও শোল্ডার ম্যাসাজ', 200, SalonArtSpec(prop: SalonProp.hands)),
    SalonService('অয়েল হেড ম্যাসাজ', 150, SalonArtSpec(hair: HairStyle.crew, prop: SalonProp.drops)),
    SalonService('ফেস ম্যাসাজ', 150, SalonArtSpec(hair: HairStyle.sidePart, prop: SalonProp.hands)),
    SalonService('ঘাড় ও পিঠ ম্যাসাজ', 300, SalonArtSpec(hair: HairStyle.fade, prop: SalonProp.backHands)),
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
