import 'package:flutter/material.dart';

import '../core/theme.dart';

/// The picture of a shop item: a large emoji that fits its name (else its category) on a tinted square. No asset
/// files, so it ships in a Shorebird patch. First match wins: keep the more specific words higher.
const _byName = <String, String>{
  'ডায়াপার': '👶', 'ন্যাপকিন': '🩹', 'থার্মোমিটার': '🌡️', 'মাস্ক': '😷', 'স্যানিটাইজার': '🧴', 'তুলা': '☁️', 'ব্যান্ড': '🩹', 'স্যাভলন': '🧴',
  'গ্লুকোমিটার': '🩸', 'স্যালাইন': '🥤', 'সিরাপ': '🧴', 'ড্রপ': '💧',
  'বীজ': '🌱', 'সার': '🌾', 'ফিড': '🐔', 'স্প্রে': '💦', 'কোদাল': '⛏️', 'কাস্তে': '🔪',
  'চাল': '🍚', 'ডাল': '🫘', 'ছোলা': '🫘', 'তেল': '🫗', 'ঘি': '🧈', 'চিনি': '🧂', 'লবণ': '🧂', 'গুড়': '🍯',
  'আটা': '🌾', 'ময়দা': '🌾', 'সুজি': '🥣', 'বেসন': '🥣',
  'হলুদ': '🟡', 'জিরা': '🌿', 'ধনেপাতা': '🌿', 'ধনিয়া': '🌿', 'রসুন': '🧄', 'আদা চা': '🍵', 'আদা': '🫚', 'মরিচ': '🌶️',
  'সাবান': '🧼', 'ডিটারজেন্ট': '🧺', 'ডিশওয়াশ': '🧽',
  'কফি': '☕', 'চা পাতা': '🍃', 'মিল্ক': '🥛', 'দুধ চা': '🍵', 'দুধ': '🥛',
  'নুডলস': '🍜', 'বিস্কুট': '🍪', 'চানাচুর': '🥜', 'মুড়ি': '🍿', 'চিপস': '🍟', 'কেক': '🍰', 'ক্রিম রোল': '🥐', 'রুটি': '🫓', 'পরোটা': '🫓',
  'ওয়াটার': '💧', 'পানির বোতল': '🍶', 'বোতলের পানি': '💧', 'ড্রিংকস': '🥤', 'জুস': '🧃', 'শরবত': '🍹',
  'সিঙ্গারা': '🥟', 'সমুচা': '🥟', 'পুরি': '🫓', 'পেঁয়াজু': '🧆', 'চপ': '🧆', 'ডিম': '🥚', 'ভাজি': '🍲',
  'চুইংগাম': '🍬', 'লজেন্স': '🍬', 'পান ': '🍃',
  'আলু': '🥔', 'পেঁয়াজ': '🧅', 'টমেটো': '🍅', 'বেগুন': '🍆', 'শসা': '🥒', 'করলা': '🥒', 'পটল': '🥒', 'লাউ': '🥒', 'শাক': '🥬',
  'চিংড়ি': '🦐', 'শুঁটকি': '🐟', 'মাছ': '🐟', 'তেলাপিয়া': '🐟', 'পাঙ্গাশ': '🐟', 'মুরগি': '🐔', 'মাংস': '🥩',
  'লেবু চা': '🍋', 'লেবু': '🍋', 'কলা': '🍌', 'পেয়ারা': '🍐', 'আপেল': '🍎', 'কমলা': '🍊', 'আম': '🥭',
  'খাতা': '📓', 'কলম': '🖊️', 'পেন্সিল ব্যাটারি': '🔋', 'পেন্সিল': '✏️', 'ফোল্ডার': '📁',
  'বাল্ব': '💡', 'ব্যাটারি': '🔋', 'মাল্টিপ্লাগ': '🔌', 'ক্যালকুলেটর': '🧮',
  'কয়েল': '🌀', 'দিয়াশলাই': '🔥', 'তালা': '🔒', 'ফেসওয়াশ': '🧴', 'লোশন': '🧴', 'শ্যাম্পু': '🧴',
  'বালতি': '🪣', 'মগ': '🍺', 'টিফিন': '🍱', 'ছাতা': '☂️', 'চাবি': '🔑', 'মোড়ক': '🎁',
  'চার্জার': '🔌', 'কেবল': '🔗', 'ইয়ারফোন': '🎧', 'টি-শার্ট': '👕', 'শার্ট': '👕', 'প্যান্ট': '👖', 'শাড়ি': '🥻',
  'পাঞ্জাবি': '👕', 'থ্রি-পিস': '👗', 'জামা': '👗', 'বোরকা': '🧕', 'ওড়না': '🧣', 'হুডি': '🧥', 'জ্যাকেট': '🧥', 'লুঙ্গি': '🩳',
  'গেঞ্জি': '🎽', 'বক্সার': '🩲', 'ব্রিফ': '🩲', 'আন্ডারওয়্যার': '🩲', 'প্যান্টি': '🩲', 'ব্রা': '👙',
  'পেটিকোট': '👗', 'ক্যামিসোল': '👚', 'ইননার': '👚', 'লেগিংস': '👖', 'টাইটস': '👖', 'মোজা': '🧦',
  'জুতা': '👟', 'স্যান্ডেল': '🩴',
  'লিপস্টিক': '💄', 'পারফিউম': '🌸', 'ঘড়ি': '⌚', 'ব্যাগ': '👜', 'চা': '🍵',
};

const _byCategory = <String, String>{
  'ওষুধ': '💊', 'ব্যথা': '💊', 'গ্যাস্ট্রিক': '💊', 'অ্যান্টিবায়োটিক': '💊', 'ঠান্ডা': '💊', 'ভিটামিন': '💊', 'ডায়াবেটিস': '💊',
  'ফার্স্ট এইড': '🩹', 'কীটনাশক': '🧪', 'বালাই': '🧪', 'যন্ত্র': '🛠️', 'খাদ্য': '🐄', 'ফসল': '🌾', 'মসলা': '🌶️',
  'কসমেটিক': '💄', 'মেকআপ': '💄', 'পোশাক': '👕', 'Clothing': '👕', 'জুতা': '👟', 'ইলেকট্রনিক্স': '💡', 'মোবাইল': '📱', 'খেলনা': '🧸', 'পানীয়': '🥤',
};

/// The emoji of a category pill: the category's own picture, else that of an item in it.
String categoryEmoji(String category, String firstItem) => itemEmoji(category, category, fallback: itemEmoji(firstItem, category));

String itemEmoji(String name, String category, {String fallback = '📦'}) {
  for (final e in _byName.entries) {
    if (name.contains(e.key)) {
      // Medicines are often named after a plain word; their category decides.
      if (name.contains('মিগ্রা')) break;
      return e.value;
    }
  }
  for (final e in _byCategory.entries) {
    if (category.contains(e.key)) return e.value;
  }
  return name.contains('মিগ্রা') ? '💊' : fallback;
}

/// A card of the two-column item grid: the picture, the name, the price and an optional last line.
class ItemCard extends StatelessWidget {
  const ItemCard({super.key, required this.name, required this.category, required this.price, this.note, this.noteColor, this.selected = false, this.onTap, this.onAdd});
  final String name, category, price;
  final String? note;
  final Color? noteColor;
  final bool selected;
  final VoidCallback? onTap;

  /// Shows a green ➕ button at the top right; [selected] turns it into a ✓.
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final t = context.tone(Tone.brand);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [t.cardStart, t.cardEnd]), borderRadius: BorderRadius.circular(18)),
        foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: selected ? Brand.b500 : t.border, width: selected ? 2.5 : 1)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          AspectRatio(
            aspectRatio: 1,
            child: Stack(fit: StackFit.expand, children: [
              DecoratedBox(
                decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Brand.b500.withValues(alpha: .10), Brand.b500.withValues(alpha: .28)])),
                child: FractionallySizedBox(widthFactor: .55, heightFactor: .55, child: FittedBox(child: Text(itemEmoji(name, category)))),
              ),
              if (onAdd != null || selected)
                Positioned(
                  top: 4,
                  right: 4,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: selected ? null : onAdd,
                    // The padding makes the touch target bigger than the circle.
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: selected ? Brand.b500 : Colors.transparent,
                          shape: BoxShape.circle,
                          border: selected ? null : Border.all(color: Colors.white, width: 1.8),
                        ),
                        child: Icon(selected ? Icons.check : Icons.add, color: Colors.white, size: 22),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: ts(13.5, weight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(price, style: ts(16, weight: FontWeight.w800, color: t.fg)),
              if (note != null) Text(note!, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(12, weight: FontWeight.w600, color: noteColor ?? context.colors.muted)),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// [cards] in rows of two, each row as tall as its taller card.
List<Widget> gridRows(List<Widget> cards) => [
      for (var i = 0; i < cards.length; i += 2)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: cards[i]),
              const SizedBox(width: 10),
              Expanded(child: i + 1 < cards.length ? cards[i + 1] : const SizedBox()),
            ]),
          ),
        ),
    ];
