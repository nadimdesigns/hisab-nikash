import { type UnitCode } from "@/lib/copy";
import { scopedKey } from "@/lib/accountScope";

export type MotherType = "dokan" | "samity" | "personal" | "education" | "salon" | "other";

export type ShopType =
  | "grocery"
  | "pharmacy"
  | "tea_stall"
  | "raw_market"
  | "other"
  | "salon"
  | "samity"
  | "personal"
  | "education"
  | "service";

export type MotherTypeInfo = {
  id: MotherType;
  title: string;
  shortTitle: string;
  emoji: string;
  description: string;
};

export const ONBOARDING_MOTHER_TYPES: readonly MotherTypeInfo[] = [
  {
    id: "dokan",
    title: "দোকানের হিসাব",
    shortTitle: "দোকানের হিসাব",
    emoji: "🏪",
    description: "মুদি, ফার্মেসী, টি স্টোর, কাঁচা বাজার বা পণ্য বিক্রির দোকান",
  },
  {
    id: "samity",
    title: "সঞ্চয় ও সমিতি",
    shortTitle: "সঞ্চয় ও সমিতি",
    emoji: "💰",
    description: "সমিতি, সঞ্চয় তহবিল, কিস্তি আদায় ও ঋণ বিতরণের হিসাব",
  },
  {
    id: "personal",
    title: "ব্যক্তিগত / পারিবারিক",
    shortTitle: "ব্যক্তিগত / পারিবারিক",
    emoji: "👨‍👩‍👧‍👦",
    description: "দৈনন্দিন বাজার, পারিবারিক আয়-ব্যয় ও ব্যক্তিগত খরচের হিসাব",
  },
  {
    id: "education",
    title: "শিক্ষা প্রতিষ্ঠান",
    shortTitle: "শিক্ষা প্রতিষ্ঠান",
    emoji: "🎓",
    description: "স্কুল, মাদ্রাসা, কোচিং সেন্টার ও শিক্ষার্থীদের ফি ব্যবস্থাপনা",
  },
  {
    id: "salon",
    title: "সেলুন / পার্লার",
    shortTitle: "সেলুন / পার্লার",
    emoji: "✂️",
    description: "হেয়ারকাট, রূপচর্চা, ফেসিয়াল ও বিউটি পার্লারের সেবা ও পণ্য",
  },
  {
    id: "other",
    title: "অন্যান্য",
    shortTitle: "অন্যান্য",
    emoji: "📋",
    description: "যেকোনো ব্যবসা, ফ্রিল্যান্সিং বা সাধারণ আয়-ব্যয়ের হিসাব",
  },
] as const;

export type OnboardingProductTemplate = {
  id: string;
  name: string;
  category: string;
  unit: UnitCode;
  costPrice: number;
  sellPrice: number;
  initialStock: number;
  reorderLevel: number;
};

export type ShopTypeInfo = {
  id: ShopType;
  title: string;
  shortTitle: string;
  emoji: string;
  description: string;
};

export const ONBOARDING_SHOP_TYPES: readonly ShopTypeInfo[] = [
  {
    id: "grocery",
    title: "মুদি / ভ্যারাইটিজ স্টোর",
    shortTitle: "মুদি দোকান",
    emoji: "🛒",
    description: "চাল, ডাল, তেল, চিনি, আটা, মসলা ও নিত্যপ্রয়োজনীয় মুদি পণ্য",
  },
  {
    id: "pharmacy",
    title: "ফার্মেসী",
    shortTitle: "ফার্মেসী",
    emoji: "💊",
    description: "ট্যাবলেট, ক্যাপসুল, সিরাপ, স্যালাইন ও জরুরি ফার্স্ট এইড ওষুধ",
  },
  {
    id: "tea_stall",
    title: "টি স্টোর",
    shortTitle: "টি স্টোর",
    emoji: "☕",
    description: "দুধ চা, লাল চা, কফি, বিস্কুট, কেক, বনরুটি ও হালকা নাশতা",
  },
  {
    id: "raw_market",
    title: "কাঁচা বাজার",
    shortTitle: "কাঁচা বাজার",
    emoji: "🥬",
    description: "শাকসবজি, আলু, পেঁয়াজ, তাজা মাছ, ব্রয়লার ও দেশি মুরগি",
  },
  {
    id: "other",
    title: "অন্যান্য দোকান",
    shortTitle: "অন্যান্য দোকান",
    emoji: "🏪",
    description: "স্টেশনারি, ইলেকট্রনিক্স, উপহার সামগ্রী বা যেকোনো খুচরা দোকান",
  },
] as const;

/**
 * What a new account starts with: 4 main categories x 3 items = 12 items, by what the account is for
 * (the onboarding no longer asks the user to tick products). Shops count stock; the other types are
 * services / entries with an "unlimited" stock of 999 and, where there is no cost, a cost of 0.
 */
type Row = [name: string, unit: UnitCode, cost: number, sell: number, stock: number, reorder: number];

const group = (type: string, category: string, rows: Row[]): OnboardingProductTemplate[] =>
  rows.map(([name, unit, costPrice, sellPrice, initialStock, reorderLevel], i) => ({
    id: `${type}-${category}-${i + 1}`,
    name,
    category,
    unit,
    costPrice,
    sellPrice,
    initialStock,
    reorderLevel,
  }));

/** Entries / services: no stock to count. */
const svc = (name: string, cost: number, sell: number): Row => [name, "piece", cost, sell, 999, 5];

export const STARTER_ITEMS: Record<ShopType, OnboardingProductTemplate[]> = {
  grocery: [
    ...group("g", "চাল", [["মিনিকেট চাল", "kg", 68, 76, 250, 50], ["নাজিরশাইল চাল", "kg", 78, 88, 150, 30], ["আতপ চাল", "kg", 55, 63, 180, 40]]),
    ...group("g", "ডাল", [["মসুর ডাল", "kg", 105, 120, 80, 20], ["মুগ ডাল", "kg", 132, 150, 45, 15], ["ছোলা", "kg", 85, 98, 60, 20]]),
    ...group("g", "তেল", [["সয়াবিন তেল ১ লিটার", "litre", 165, 178, 60, 20], ["সরিষার তেল ৫০০ মিলি", "packet", 145, 165, 30, 10], ["পাম তেল", "litre", 138, 152, 40, 15]]),
    ...group("g", "চিনি ও লবণ", [["চিনি", "kg", 115, 128, 100, 25], ["লবণ ১ কেজি", "packet", 36, 42, 80, 25], ["গুড়", "kg", 150, 175, 22, 10]]),
  ],
  pharmacy: [
    ...group("p", "ব্যথা ও জ্বর", [["প্যারাসিটামল ৫০০ মিগ্রা (পাতা)", "packet", 12, 15, 120, 30], ["নাপা এক্সট্রা (পাতা)", "packet", 20, 25, 100, 25], ["ইবুপ্রোফেন ৪০০ মিগ্রা (পাতা)", "packet", 18, 22, 80, 20]]),
    ...group("p", "গ্যাস্ট্রিক", [["ওমিপ্রাজল ২০ মিগ্রা (পাতা)", "packet", 35, 42, 100, 25], ["এসোমিপ্রাজল ২০ মিগ্রা (পাতা)", "packet", 55, 65, 80, 20], ["অ্যান্টাসিড সিরাপ", "piece", 60, 75, 40, 10]]),
    ...group("p", "স্যালাইন ও ভিটামিন", [["ওরস্যালাইন", "packet", 4, 5, 300, 60], ["ভিটামিন সি (পাতা)", "packet", 30, 40, 60, 15], ["মাল্টিভিটামিন (বোতল)", "piece", 180, 220, 25, 8]]),
    ...group("p", "ফার্স্ট এইড", [["ব্যান্ডেজ", "piece", 10, 15, 100, 25], ["স্যাভলন ১০০ মিলি", "piece", 70, 90, 30, 10], ["তুলা", "packet", 25, 35, 50, 15]]),
  ],
  tea_stall: [
    ...group("t", "চা", [["দুধ চা", "piece", 6, 15, 300, 60], ["লাল চা", "piece", 3, 10, 300, 60], ["আদা চা", "piece", 7, 20, 200, 50]]),
    ...group("t", "কফি ও পানীয়", [["কফি", "piece", 12, 30, 150, 40], ["লেবুর শরবত", "piece", 8, 20, 100, 30], ["বোতলের পানি ৫০০ মিলি", "piece", 12, 20, 80, 20]]),
    ...group("t", "বিস্কুট ও কেক", [["বিস্কুট", "piece", 3, 5, 300, 80], ["কেক", "piece", 10, 15, 100, 25], ["বনরুটি", "piece", 8, 12, 100, 25]]),
    ...group("t", "নাশতা", [["সিঙ্গারা", "piece", 6, 10, 100, 30], ["পুরি", "piece", 5, 8, 100, 30], ["সেদ্ধ ডিম", "piece", 10, 15, 60, 20]]),
  ],
  raw_market: [
    ...group("r", "সবজি", [["আলু", "kg", 32, 40, 150, 40], ["পেঁয়াজ", "kg", 55, 68, 120, 30], ["টমেটো", "kg", 60, 80, 60, 20]]),
    ...group("r", "মাছ", [["রুই মাছ", "kg", 280, 330, 40, 10], ["তেলাপিয়া", "kg", 180, 220, 40, 10], ["পাঙ্গাশ", "kg", 150, 190, 40, 10]]),
    ...group("r", "মাংস ও ডিম", [["ব্রয়লার মুরগি", "kg", 170, 200, 50, 15], ["দেশি মুরগি", "kg", 380, 450, 20, 6], ["ডিম", "hali", 42, 50, 60, 20]]),
    ...group("r", "শাক ও মসলা", [["কাঁচা মরিচ", "kg", 90, 120, 15, 5], ["ধনেপাতা", "kg", 70, 100, 10, 4], ["লেবু", "hali", 25, 40, 40, 12]]),
  ],
  other: [
    ...group("o", "স্টেশনারি", [["খাতা / নোটবুক", "piece", 35, 45, 60, 15], ["বলপেন কলম", "piece", 3.5, 5, 200, 50], ["পেন্সিল ও ইরেজার সেট", "piece", 10, 15, 80, 20]]),
    ...group("o", "ইলেকট্রনিক্স", [["ক্যালকুলেটর", "piece", 200, 260, 15, 5], ["পেন্সিল ব্যাটারি (জোড়া)", "packet", 14, 20, 100, 25], ["এলইডি বাল্ব ১২ ওয়াট", "piece", 95, 125, 30, 10]]),
    ...group("o", "গৃহস্থালি", [["মশার কয়েল প্যাকেট", "packet", 55, 70, 40, 12], ["স্কচটেপ রুল", "piece", 18, 25, 50, 15], ["দিয়াশলাই বক্স (ডজন)", "dozen", 22, 30, 30, 10]]),
    ...group("o", "উপহার", [["ছাতা", "piece", 280, 350, 18, 5], ["চাবির রিং", "piece", 20, 35, 40, 10], ["উপহারের মোড়ক", "piece", 10, 20, 60, 15]]),
  ],
  salon: [
    ...group("s", "হেয়ারকেয়ার", [svc("চুল কাটা / হেয়ারকাট", 20, 120), svc("বাচ্চাদের চুল কাটা", 20, 100), svc("হেয়ার ওয়াশ ও শ্যাম্পু", 30, 100)]),
    ...group("s", "শেভিং ও গ্রুমিং", [svc("দাড়ি কাটা / শেভিং", 15, 60), svc("দাড়ি ট্রিম ও স্টাইলিশ শেপ", 20, 80), svc("হেড ও শোল্ডার ম্যাসাজ", 30, 200)]),
    ...group("s", "স্কিনকেয়ার", [svc("ফেসিয়াল / স্কিন ক্লিনআপ", 150, 500), svc("গোল্ড ফেসিয়াল ও স্ক্রাব", 250, 800), svc("ফেস ব্লিচ ও গ্লো প্যাক", 100, 350)]),
    ...group("s", "স্পা ও কালার", [svc("হেয়ার স্পা ও ডিপ কন্ডিশনিং", 200, 700), svc("চুল কালার / হেয়ার ডাই", 150, 400), svc("ম্যানিকিওর ও পেডিকিওর", 120, 450)]),
  ],
  samity: [
    ...group("m", "সঞ্চয়", [svc("মাসিক সঞ্চয় কিস্তি", 0, 1000), svc("সাপ্তাহিক সঞ্চয় কিস্তি", 0, 250), svc("দৈনিক ক্ষুদ্র সঞ্চয়", 0, 50)]),
    ...group("m", "ঋণ ও কিস্তি", [svc("ঋণ বিতরণ / লোন", 0, 10000), svc("ঋণের মাসিক কিস্তি আদায়", 0, 1200), svc("ঋণের সাপ্তাহিক কিস্তি আদায়", 0, 300)]),
    ...group("m", "ফি ও জরিমানা", [svc("সদস্য ভর্তি ফি", 0, 200), svc("পাসবই ও আবেদন ফরম ফি", 15, 50), svc("বিলম্ব কিস্তি জরিমানা", 0, 50)]),
    ...group("m", "তহবিল ও মূলধন", [svc("জরুরি কল্যাণ তহবিল অনুদান", 0, 100), svc("শেয়ার মূলধন ক্রয়", 0, 500), svc("মাসিক ডিপিএস জমা", 0, 500)]),
  ],
  personal: [
    ...group("n", "বাজার", [svc("দৈনন্দিন বাজার খরচ", 0, 600), svc("মাছ, মাংস ও ডিম কেনা", 0, 1200), svc("ফল ও সবজি", 0, 400)]),
    ...group("n", "বিল ও ভাড়া", [svc("মাসিক বাসা ভাড়া", 0, 12000), svc("বিদ্যুৎ ও গ্যাস বিল", 0, 1800), svc("পানি ও ময়লা বিল", 0, 400)]),
    ...group("n", "স্বাস্থ্য ও শিক্ষা", [svc("ডাক্তার ভিজিট ও ওষুধ খরচ", 0, 1000), svc("সন্তানদের পড়াশোনা ও বেতন", 0, 2500), svc("প্রাইভেট টিউটর খরচ", 0, 1500)]),
    ...group("n", "যাতায়াত ও অন্যান্য", [svc("রিকশা, বাস ও যাতায়াত", 0, 200), svc("মোবাইল রিচার্জ ও ইন্টারনেট", 0, 600), svc("পারিবারিক অনুষ্ঠান ও উপহার", 0, 1500)]),
  ],
  education: [
    ...group("e", "টিউশন ও ভর্তি", [svc("মাসিক টিউশন ফি", 0, 1500), svc("নতুন শিক্ষার্থী ভর্তি ফি", 0, 3000), svc("বাৎসরিক সেশন চার্জ", 0, 2000)]),
    ...group("e", "পরীক্ষা ও সনদ", [svc("সেমিস্টার / টার্ম পরীক্ষার ফি", 0, 500), svc("সনদপত্র ও প্রশংসাপত্র ফি", 50, 200), svc("ল্যাব ও কম্পিউটার চার্জ", 0, 300)]),
    ...group("e", "কোচিং ও পরিবহন", [svc("কোচিং ও স্পেশাল ক্লাস ফি", 0, 1200), svc("পরিবহন / স্কুল বাস ভাড়া", 0, 1000), svc("হোস্টেল / মেস ফি", 0, 3000)]),
    ...group("e", "উপকরণ", [svc("পাঠ্যবই, খাতা ও ডায়েরি সেট", 500, 850), svc("স্কুল ড্রেস ও ব্যাজ ফি", 400, 650), svc("আইডি কার্ড ও ডায়েরি ফি", 30, 100)]),
  ],
  // Not offered in the onboarding (the old "service" type); kept so older accounts of this type still resolve.
  service: [
    ...group("v", "সেবা", [svc("সেবা চার্জ", 0, 500), svc("ভিজিট ও পরিদর্শন চার্জ", 80, 300), svc("মেরামত ও টেকনিক্যাল সার্ভিস", 250, 1000)]),
    ...group("v", "পরামর্শ", [svc("পরামর্শ ফি", 0, 300), svc("ইনস্টলেশন চার্জ", 100, 600), svc("সার্ভিসিং চার্জ", 100, 400)]),
    ...group("v", "ডেলিভারি", [svc("হোম ডেলিভারি", 30, 80), svc("পিক অ্যান্ড ড্রপ", 50, 150), svc("পণ্য পরিবহন", 300, 800)]),
    ...group("v", "অন্যান্য", [svc("জরুরি সেবা চার্জ", 100, 500), svc("অতিরিক্ত কাজের চার্জ", 0, 200), svc("সেবা প্যাকেজ", 300, 1200)]),
  ],
};

/** The 12 items (4 categories x 3) a new account of this type starts with. */
export function starterItems(type: ShopType): OnboardingProductTemplate[] {
  return STARTER_ITEMS[type] ?? STARTER_ITEMS.other;
}

/**
 * Persists the user-selected products into the shop store so when the app
 * loads for the new user or demo account, their chosen inventory is ready.
 */
export function seedCustomShopProducts(
  selectedTemplates: OnboardingProductTemplate[],
  shopType: ShopType,
  accountId: string,
  isDemo = false
): void {
  if (typeof window === "undefined") return;

  const today = new Date();
  const inMonths = (months: number) => {
    const d = new Date(today);
    d.setMonth(d.getMonth() + months);
    return d.toISOString().slice(0, 10);
  };

  const products = selectedTemplates.map((t, idx) => ({
    id: `p-${Date.now().toString(36)}-${idx}-${Math.random().toString(36).slice(2, 6)}`,
    name: t.name,
    sku: `${t.category.slice(0, 3).toUpperCase()}-${idx + 101}`,
    category: t.category,
    unit: t.unit,
    batch: "",
    expiry: inMonths(10),
    stock: t.initialStock,
    reorderLevel: t.reorderLevel,
    costPrice: t.costPrice,
    sellPrice: t.sellPrice,
  }));

  const sales: Array<{
    id: string;
    date: string;
    customer: string;
    items: Array<{ productId: string; name: string; qty: number; unitPrice: number; unitCost: number }>;
    total: number;
    cost: number;
    saleType: "cash" | "credit";
    amountPaid: number;
  }> = [];

  const purchases: Array<{
    id: string;
    date: string;
    supplier: string;
    supplierCompany?: string;
    supplierPhone?: string;
    items: Array<{ productId: string; name: string; qty: number; unitCost: number }>;
    total: number;
  }> = [];

  if (isDemo && products.length > 0) {
    const customers = ["নগদ কাস্টমার", "রহিম উদ্দিন", "আয়েশা সিদ্দিকা", "করিম হোসেন", "সুমাইয়া আক্তার", "তানভীর আহমেদ"];
    for (let i = 18; i >= 0; i--) {
      const d = new Date(today);
      d.setDate(d.getDate() - i);
      const m = products[Math.floor(Math.random() * products.length)];
      const qty = m.unit === "kg" || m.unit === "litre" ? 1 + Math.floor(Math.random() * 4) * 0.5 : 1 + Math.floor(Math.random() * 3);
      const customer = customers[Math.floor(Math.random() * customers.length)];
      const total = Math.round(qty * m.sellPrice);
      const cost = Math.round(qty * m.costPrice);
      const isCredit = customer !== "নগদ কাস্টমার" && Math.random() < 0.35;
      sales.push({
        id: `demo-s-${i}`,
        date: d.toISOString(),
        customer,
        items: [{ productId: m.id, name: m.name, qty, unitPrice: m.sellPrice, unitCost: m.costPrice }],
        total,
        cost,
        saleType: isCredit ? "credit" : "cash",
        amountPaid: isCredit ? Math.round(total * 0.4) : total,
      });
    }

    const suppliers = ["সোনালী ট্রেডার্স", "ঢাকা সাপ্লাইয়ার্স", "মেসার্স রহিম ট্রেডার্স"];
    for (let i = 0; i < 3; i++) {
      const d = new Date(today);
      d.setDate(d.getDate() - (20 - i * 7));
      const m = products[Math.floor(Math.random() * products.length)];
      const qty = 10 + Math.floor(Math.random() * 20);
      purchases.push({
        id: `demo-p-${i}`,
        date: d.toISOString(),
        supplier: suppliers[i],
        supplierCompany: `${suppliers[i]} কোং`,
        items: [{ productId: m.id, name: m.name, qty, unitCost: m.costPrice }],
        total: Math.round(qty * m.costPrice),
      });
    }
  }

  try {
    const storeData = {
      state: {
        products,
        sales,
        purchases,
      },
      version: 0,
    };
    window.localStorage.setItem(scopedKey("dokan-store-v1", accountId), JSON.stringify(storeData));
    window.localStorage.setItem(scopedKey("hisab-nikash-shop-type", accountId), shopType);
  } catch {
    /* quota ignore */
  }
}

export function getOnboardingTypeInfo(id: string): { title: string; shortTitle: string; emoji: string } {
  const mother = ONBOARDING_MOTHER_TYPES.find((m) => m.id === id);
  if (mother) return mother;
  const shop = ONBOARDING_SHOP_TYPES.find((s) => s.id === id);
  if (shop) return shop;
  return { title: "দোকানের হিসাব", shortTitle: "দোকান", emoji: "🏪" };
}

