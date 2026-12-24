// What an account is for (chosen once at signup) decides the words, icons and the entry forms.
// The data is the same for every type (items, sales, purchases, people); only the presentation changes.

enum ProfileKey { retail, samity, personal, education, salon }

enum NavTab { home, items, sale, accounting, people }

/// The modes of the "new entry" screen. Shops have all four, the other types use cash (income) and credit (money out).
enum SaleMode { cash, credit, payment, purchase }

class Profile {
  const Profile({
    required this.key,
    required this.label,
    required this.tagline,
    required this.homeLabel,
    required this.itemsLabel,
    required this.saleLabel,
    required this.accountingLabel,
    required this.peopleLabel,
    required this.homeIcon,
    required this.itemsIcon,
    required this.saleIcon,
    required this.accountingIcon,
    required this.peopleIcon,
    required this.expenseIcon,
    required this.customerWord,
    required this.itemWord,
    required this.dueWord,
    required this.sellPriceLabel,
    required this.costPriceLabel,
    required this.profitLabel,
    required this.tracksStock,
    required this.cashTab,
    required this.secondTab,
    required this.cashTitle,
    required this.secondTitle,
    required this.outflowNav,
  });

  final ProfileKey key;
  final String label;
  final String tagline;
  final String homeLabel;
  final String itemsLabel;
  final String saleLabel;
  final String accountingLabel;
  final String peopleLabel;
  final String homeIcon;
  final String itemsIcon;
  /// Emoji in the centre button; null keeps the ৳ mark.
  final String? saleIcon;
  final String accountingIcon;
  final String peopleIcon;
  final String expenseIcon;
  final String customerWord; // কাস্টমার / সদস্য / শিক্ষার্থী / ব্যক্তি
  final String itemWord; // পণ্য / সেবা / ফি / খাত
  final String dueWord; // বাকি / বকেয়া / পাওনা
  final String sellPriceLabel;
  final String costPriceLabel;
  final String profitLabel;
  final bool tracksStock;
  final String cashTab; // first tab of the entry screen
  final String secondTab; // second tab (credit / expense / withdrawal)
  final String cashTitle;
  final String secondTitle;
  /// The second nav button is "money out" (opens the entry screen's second tab) instead of the items page.
  final bool outflowNav;

  bool get isRetail => key == ProfileKey.retail;
  bool get isPersonal => key == ProfileKey.personal;
  bool get isSamity => key == ProfileKey.samity;
  bool get isSalon => key == ProfileKey.salon;
  bool get isEducation => key == ProfileKey.education;

  /// Everything except shops has exactly two entry tabs: money in and money out.
  bool get twoTabs => !isRetail;

  String get dueLabel => dueWord;
}

const _retail = Profile(
  key: ProfileKey.retail,
  label: 'দোকান',
  tagline: 'দোকানের হিসাব',
  homeLabel: 'হোম',
  itemsLabel: 'স্টক',
  saleLabel: 'বিক্রয়',
  accountingLabel: 'হিসাব',
  peopleLabel: 'সদস্য',
  homeIcon: '🏠',
  itemsIcon: '📦',
  saleIcon: null,
  accountingIcon: '📊',
  peopleIcon: '👥',
  expenseIcon: '💰',
  customerWord: 'সদস্য',
  itemWord: 'পণ্য',
  dueWord: 'বাকি',
  sellPriceLabel: 'বিক্রয় মূল্য',
  costPriceLabel: 'মূল্য (ক্রয়)',
  profitLabel: 'লাভ',
  tracksStock: true,
  cashTab: 'নগদ বিক্রি',
  secondTab: 'বাকি বিক্রি',
  cashTitle: 'নগদ বিক্রি',
  secondTitle: 'বাকি বিক্রি',
  outflowNav: false,
);

const _salon = Profile(
  key: ProfileKey.salon,
  label: 'সেলুন / পার্লার',
  tagline: 'সেলুন ও পার্লার ম্যানেজমেন্ট',
  homeLabel: 'হোম',
  itemsLabel: 'সেবা',
  saleLabel: 'বিল',
  accountingLabel: 'হিসাব',
  peopleLabel: 'কাস্টমার',
  homeIcon: '🏠',
  itemsIcon: '✂️',
  saleIcon: '🧾',
  accountingIcon: '📊',
  peopleIcon: '💇',
  expenseIcon: '💸',
  customerWord: 'কাস্টমার',
  itemWord: 'সেবা',
  dueWord: 'বাকি',
  sellPriceLabel: 'সেবার মূল্য',
  costPriceLabel: 'খরচ (যদি থাকে)',
  profitLabel: 'নিট আয়',
  tracksStock: false,
  cashTab: 'নগদ বিল',
  secondTab: 'খরচ',
  cashTitle: 'নগদ বিল',
  secondTitle: 'সেলুন খরচ',
  outflowNav: false,
);

const _samity = Profile(
  key: ProfileKey.samity,
  label: 'সঞ্চয় ও সমিতি',
  tagline: 'সমিতি ও গ্রুপ ফান্ডিং',
  homeLabel: 'হোম',
  itemsLabel: 'উত্তোলন',
  saleLabel: 'চাঁদা জমা',
  accountingLabel: 'তহবিল',
  peopleLabel: 'সদস্য',
  homeIcon: '🏠',
  itemsIcon: '💸',
  saleIcon: '💵',
  accountingIcon: '🏦',
  peopleIcon: '🤝',
  expenseIcon: '💸',
  customerWord: 'সদস্য',
  itemWord: 'খাত',
  dueWord: 'বকেয়া',
  sellPriceLabel: 'চাঁদার পরিমাণ',
  costPriceLabel: 'ব্যয় (যদি থাকে)',
  profitLabel: 'নিট তহবিল',
  tracksStock: false,
  cashTab: 'চাঁদা জমা',
  secondTab: 'উত্তোলন',
  cashTitle: 'চাঁদা জমা',
  secondTitle: 'উত্তোলন',
  outflowNav: true,
);

const _personal = Profile(
  key: ProfileKey.personal,
  label: 'ব্যক্তিগত / পারিবারিক',
  tagline: 'ব্যক্তিগত / পারিবারিক হিসাব',
  homeLabel: 'হোম',
  itemsLabel: 'খরচ',
  saleLabel: 'আয়',
  accountingLabel: 'হিসাব',
  peopleLabel: 'সঞ্চয়',
  homeIcon: '🏠',
  itemsIcon: '🗂️',
  saleIcon: '💵',
  accountingIcon: '📒',
  peopleIcon: '🐷',
  expenseIcon: '💸',
  customerWord: 'ব্যক্তি',
  itemWord: 'খাত',
  dueWord: 'পাওনা',
  sellPriceLabel: 'টাকার পরিমাণ',
  costPriceLabel: 'খরচ (যদি থাকে)',
  profitLabel: 'সঞ্চয়',
  tracksStock: false,
  cashTab: 'নগদ আয়',
  secondTab: 'খরচ',
  cashTitle: 'নগদ আয়',
  secondTitle: 'খরচ',
  outflowNav: true,
);

const _education = Profile(
  key: ProfileKey.education,
  label: 'শিক্ষা প্রতিষ্ঠান',
  tagline: 'স্কুল, কোচিং ও মাদ্রাসা হিসাব',
  homeLabel: 'হোম',
  itemsLabel: 'ফি',
  saleLabel: 'ফি আদায়',
  accountingLabel: 'হিসাব',
  peopleLabel: 'শিক্ষার্থী',
  homeIcon: '🏠',
  itemsIcon: '🎓',
  saleIcon: '💵',
  accountingIcon: '🧾',
  peopleIcon: '🧑‍🎓',
  expenseIcon: '💸',
  customerWord: 'শিক্ষার্থী',
  itemWord: 'ফি',
  dueWord: 'বকেয়া',
  sellPriceLabel: 'ফি-এর পরিমাণ',
  costPriceLabel: 'খরচ (যদি থাকে)',
  profitLabel: 'নিট ব্যালেন্স',
  tracksStock: false,
  cashTab: 'ফি আদায়',
  secondTab: 'খরচ',
  cashTitle: 'ফি আদায়',
  secondTitle: 'প্রতিষ্ঠান খরচ',
  outflowNav: false,
);

const Map<ProfileKey, Profile> profiles = {
  ProfileKey.retail: _retail,
  ProfileKey.salon: _salon,
  ProfileKey.samity: _samity,
  ProfileKey.personal: _personal,
  ProfileKey.education: _education,
};

// 'tea_stall' and 'raw_market' are no longer offered at signup (পাইকারি বাজার and ফ্যাশন / কসমেটিকস replaced them) but
// accounts that already have them keep working as shops.
const _retailTypes = {'grocery', 'pharmacy', 'tea_stall', 'raw_market', 'wholesale', 'fashion', 'agriculture', 'other'};
const allShopTypes = ['grocery', 'pharmacy', 'tea_stall', 'raw_market', 'wholesale', 'fashion', 'agriculture', 'other', 'salon', 'samity', 'personal', 'education', 'service'];

bool isRetailShopType(String? t) => t != null && _retailTypes.contains(t);
bool isKnownShopType(Object? t) => t is String && allShopTypes.contains(t);

ProfileKey profileKeyFor(String? shopType) {
  switch (shopType) {
    case 'salon':
      return ProfileKey.salon;
    case 'samity':
      return ProfileKey.samity;
    case 'personal':
      return ProfileKey.personal;
    case 'education':
      return ProfileKey.education;
    default:
      return ProfileKey.retail;
  }
}

Profile profileFor(String? shopType) => profiles[profileKeyFor(shopType)]!;

// ---- onboarding choices ------------------------------------------------------------------------

class TypeChoice {
  const TypeChoice(this.id, this.title, this.emoji);
  final String id;
  final String title;
  final String emoji;
}

/// "কিসের হিসাব রাখতে চান?" The first choice leads to the shop types, the others are the account type.
const motherTypes = [
  TypeChoice('dokan', 'দোকানের হিসাব', '🏪'),
  TypeChoice('samity', 'সঞ্চয় ও সমিতি', '💰'),
  TypeChoice('personal', 'ব্যক্তিগত / পারিবারিক', '👨‍👩‍👧‍👦'),
  TypeChoice('education', 'শিক্ষা প্রতিষ্ঠান', '🎓'),
  TypeChoice('salon', 'সেলুন / পার্লার', '✂️'),
  TypeChoice('other', 'অন্যান্য', '📋'),
];

const shopTypes = [
  TypeChoice('grocery', 'মুদি / ভ্যারাইটিজ স্টোর', '🛒'),
  TypeChoice('pharmacy', 'ফার্মেসী', '💊'),
  TypeChoice('wholesale', 'পাইকারি বাজার', '📦'),
  TypeChoice('fashion', 'ফ্যাশন / কসমেটিকস', '👗'),
  TypeChoice('agriculture', 'কৃষি পণ্য', '🌾'),
  TypeChoice('other', 'অন্যান্য দোকান', '🏪'),
];

/// Shop types that are no longer in the signup picker; their accounts keep the old name.
const legacyShopTypes = [
  TypeChoice('tea_stall', 'টি স্টোর', '☕'),
  TypeChoice('raw_market', 'কাঁচা বাজার', '🥬'),
];

String typeTitle(String id) {
  for (final c in [...shopTypes, ...legacyShopTypes, ...motherTypes]) {
    if (c.id == id) return c.title;
  }
  return 'দোকানের হিসাব';
}
