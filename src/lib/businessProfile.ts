import { useMemo, useSyncExternalStore } from "react";
import { scopedKey } from "@/lib/accountScope";

/**
 * What the account is for (picked in onboarding) decides the words, icons and which shop-only parts
 * (stock, expiry) the screens show. The data model is the same for every type (items, entries,
 * people, expenses); only the vocabulary and a few widgets change, so changing the type never moves data.
 *
 * Screens write their text once in the shop's own words (পণ্য, কাস্টমার, বিক্রি, ক্রয়, পাইকার, বাকি, স্টক)
 * and pass it through `v()` from `useBusinessProfile()`; a salon, a samity, a school... then reads its own
 * words. Text that is not about these things is left untouched.
 */

export type ProfileKey =
  | "retail"
  | "grocery"
  | "pharmacy"
  | "tea"
  | "market"
  | "service"
  | "salon"
  | "samity"
  | "personal"
  | "education";

export type Terms = {
  customer: string;
  item: string;
  stock: string;
  sale: string;
  purchase: string;
  supplier: string;
  due: string;
};

export type BusinessProfile = {
  key: ProfileKey;
  /** Shown in the style guide. */
  label: string;
  tagline: string;
  terms: Terms;
  /** The "ক্রয় / খরচ" tab/heading. */
  purchaseExpense: string;
  /** "লাভ" on the home cards. */
  profit: string;
  /** Price fields of an item. */
  sellPrice: string;
  costPrice: string;
  nav: { home: string; items: string; accounting: string; people: string; sale: string };
  icons: {
    home: string;
    items: string;
    accounting: string;
    people: string;
    /** Emoji for the centre button; undefined keeps the default "বিক্রি" glyph. */
    sale?: string;
    purchases: string;
    expenses: string;
  };
  /** Quantity on hand matters (shops). False for services, samity, personal and school accounts. */
  tracksStock: boolean;
  /** Items expire (medicine, food). */
  tracksExpiry: boolean;
};

const RETAIL_TERMS: Terms = {
  customer: "কাস্টমার",
  item: "পণ্য",
  stock: "স্টক",
  sale: "বিক্রি",
  purchase: "ক্রয়",
  supplier: "পাইকার",
  due: "বাকি",
};

const base = {
  sellPrice: "বিক্রয় মূল্য",
  costPrice: "মূল্য (ক্রয়)",
  purchaseExpense: "ক্রয় / খরচ",
  profit: "লাভ",
  tracksStock: true,
  tracksExpiry: false,
} as const;

const RETAIL_ICONS = { home: "🏠", items: "📦", accounting: "📊", people: "👥", purchases: "🚚", expenses: "💰" } as const;

export const PROFILES: Record<ProfileKey, BusinessProfile> = {
  retail: {
    ...base,
    key: "retail",
    label: "দোকান (সাধারণ)",
    tagline: "দোকানের হিসাব",
    terms: RETAIL_TERMS,
    nav: { home: "হোম", items: "স্টক", accounting: "হিসাব", people: "কাস্টমার", sale: "বিক্রয়" },
    icons: { ...RETAIL_ICONS },
  },
  grocery: {
    ...base,
    key: "grocery",
    label: "মুদি দোকান",
    tagline: "মুদি দোকানের হিসাব",
    terms: RETAIL_TERMS,
    nav: { home: "হোম", items: "স্টক", accounting: "হিসাব", people: "কাস্টমার", sale: "বিক্রয়" },
    icons: { ...RETAIL_ICONS, items: "🛒" },
  },
  pharmacy: {
    ...base,
    key: "pharmacy",
    label: "ফার্মেসী",
    tagline: "ফার্মেসীর হিসাব",
    terms: { ...RETAIL_TERMS, item: "ওষুধ", supplier: "ডিস্ট্রিবিউটর" },
    nav: { home: "হোম", items: "ওষুধ", accounting: "হিসাব", people: "কাস্টমার", sale: "বিক্রয়" },
    icons: { ...RETAIL_ICONS, items: "💊" },
    tracksExpiry: true,
  },
  tea: {
    ...base,
    key: "tea",
    label: "টি স্টোর",
    tagline: "টি স্টোরের হিসাব",
    terms: { ...RETAIL_TERMS, item: "আইটেম", supplier: "সরবরাহকারী" },
    nav: { home: "হোম", items: "আইটেম", accounting: "হিসাব", people: "কাস্টমার", sale: "বিক্রয়" },
    icons: { ...RETAIL_ICONS, items: "☕" },
  },
  market: {
    ...base,
    key: "market",
    label: "কাঁচা বাজার",
    tagline: "কাঁচা বাজারের হিসাব",
    terms: { ...RETAIL_TERMS, customer: "ক্রেতা", supplier: "আড়তদার" },
    nav: { home: "হোম", items: "মাল", accounting: "হিসাব", people: "ক্রেতা", sale: "বিক্রয়" },
    icons: { ...RETAIL_ICONS, items: "🥬" },
  },
  service: {
    ...base,
    key: "service",
    label: "সেবা ব্যবসা",
    tagline: "সেবা ব্যবসার হিসাব",
    terms: { customer: "ক্লায়েন্ট", item: "সেবা", stock: "সেবা", sale: "বিল", purchase: "খরচ", supplier: "সরবরাহকারী", due: "বকেয়া" },
    purchaseExpense: "খরচ",
    sellPrice: "সেবার মূল্য",
    costPrice: "খরচ (যদি থাকে)",
    nav: { home: "হোম", items: "সেবা", accounting: "হিসাব", people: "ক্লায়েন্ট", sale: "বিল" },
    icons: { home: "🏠", items: "🛠️", accounting: "🧾", people: "🧑‍💼", sale: "🧾", purchases: "🧾", expenses: "💰" },
    tracksStock: false,
  },
  salon: {
    ...base,
    key: "salon",
    label: "সেলুন / পার্লার",
    tagline: "সেলুন / পার্লারের হিসাব",
    terms: { customer: "কাস্টমার", item: "সেবা", stock: "সেবা", sale: "বিল", purchase: "খরচ", supplier: "সরবরাহকারী", due: "বাকি" },
    purchaseExpense: "খরচ",
    sellPrice: "সেবার মূল্য",
    costPrice: "খরচ (যদি থাকে)",
    nav: { home: "হোম", items: "সেবা", accounting: "হিসাব", people: "কাস্টমার", sale: "বিল" },
    icons: { home: "🏠", items: "✂️", accounting: "📊", people: "💇", sale: "🧾", purchases: "🧴", expenses: "💰" },
    tracksStock: false,
  },
  samity: {
    ...base,
    key: "samity",
    label: "সঞ্চয় ও সমিতি",
    tagline: "সঞ্চয় ও সমিতির হিসাব",
    terms: { customer: "সদস্য", item: "খাত", stock: "খাত", sale: "আদায়", purchase: "ব্যয়", supplier: "খাত", due: "বকেয়া" },
    purchaseExpense: "ঋণ / ব্যয়",
    profit: "নিট",
    sellPrice: "টাকার পরিমাণ",
    costPrice: "খরচ (যদি থাকে)",
    nav: { home: "হোম", items: "খাত", accounting: "হিসাব", people: "সদস্য", sale: "আদায়" },
    icons: { home: "🏠", items: "💰", accounting: "🏦", people: "🤝", sale: "💵", purchases: "🏦", expenses: "🧾" },
    tracksStock: false,
  },
  personal: {
    ...base,
    key: "personal",
    label: "ব্যক্তিগত / পারিবারিক",
    tagline: "ব্যক্তিগত / পারিবারিক হিসাব",
    terms: { customer: "ব্যক্তি", item: "খাত", stock: "খাত", sale: "আয়", purchase: "খরচ", supplier: "খাত", due: "পাওনা" },
    purchaseExpense: "খরচ",
    profit: "সঞ্চয়",
    sellPrice: "টাকার পরিমাণ",
    costPrice: "খরচ (যদি থাকে)",
    nav: { home: "হোম", items: "খাত", accounting: "হিসাব", people: "ব্যক্তি", sale: "আয়" },
    icons: { home: "🏠", items: "🗂️", accounting: "📒", people: "👤", sale: "💵", purchases: "🧾", expenses: "💸" },
    tracksStock: false,
  },
  education: {
    ...base,
    key: "education",
    label: "শিক্ষা প্রতিষ্ঠান",
    tagline: "শিক্ষা প্রতিষ্ঠানের হিসাব",
    terms: { customer: "শিক্ষার্থী", item: "ফি", stock: "ফি", sale: "ফি আদায়", purchase: "খরচ", supplier: "খাত", due: "বকেয়া" },
    purchaseExpense: "খরচ",
    profit: "নিট",
    sellPrice: "ফি-এর পরিমাণ",
    costPrice: "খরচ (যদি থাকে)",
    nav: { home: "হোম", items: "ফি", accounting: "হিসাব", people: "শিক্ষার্থী", sale: "ফি আদায়" },
    icons: { home: "🏠", items: "🎓", accounting: "🧾", people: "🧑‍🎓", sale: "🎓", purchases: "🧾", expenses: "💰" },
    tracksStock: false,
  },
};

/** The stored onboarding choice (`ShopType`) -> which vocabulary. Unknown / missing = the plain shop one. */
export function profileKeyFor(shopType: string | null | undefined): ProfileKey {
  switch (shopType) {
    case "grocery":
      return "grocery";
    case "pharmacy":
      return "pharmacy";
    case "tea_stall":
      return "tea";
    case "raw_market":
      return "market";
    case "service":
      return "service";
    case "salon":
      return "salon";
    case "samity":
      return "samity";
    case "personal":
      return "personal";
    case "education":
      return "education";
    default:
      return "retail";
  }
}

// ---- wording -------------------------------------------------------------------------------

const VOWEL_END = /[া-ৌঅ-ঔৗ]$/; // dependent vowel signs (া ি ী ু ূ ৃ ে ৈ ো ৌ) and independent vowels

/** "of": ফি -> ফির, সদস্য -> সদস্যের. */
const genitive = (w: string) => (VOWEL_END.test(w) ? `${w}র` : `${w}ের`);
/** "in/at": সেবা -> সেবাতে, খাত -> খাতে. */
const locative = (w: string) => (VOWEL_END.test(w) ? `${w}তে` : `${w}ে`);

type Source = { word: string; key: keyof Terms; suffixes: string[]; notAfter?: string };

const SOURCES: Source[] = [
  { word: "কাস্টমার", key: "customer", suffixes: ["ের", "কে", "দের"] },
  { word: "পণ্য", key: "item", suffixes: ["ের", "গুলো", "কে"] },
  { word: "স্টক", key: "stock", suffixes: ["ের", "ে"] },
  { word: "বিক্রি", key: "sale", suffixes: ["র", "তে", "কে"] },
  // "বিক্রয়" (selling price) contains "ক্রয়": not ours.
  { word: "ক্রয়", key: "purchase", suffixes: ["ের"], notAfter: "বি" },
  { word: "পাইকার", key: "supplier", suffixes: ["ের", "দের"] },
  { word: "বাকি", key: "due", suffixes: ["র", "তে"] },
];

function derive(target: string, suffix: string): string {
  if (suffix === "") return target;
  if (suffix === "ের" || suffix === "র") return genitive(target);
  if (suffix === "ে" || suffix === "তে") return locative(target);
  return `${target}${suffix}`; // কে, দের, গুলো
}

export type Translator = (text: string) => string;

/** Turns text written in the shop's words into the profile's words. Pure; exported for tests. */
export function makeTranslator(profile: BusinessProfile): Translator {
  const phrases: [string, string][] = [
    ["ক্রয় / খরচ", profile.purchaseExpense],
    ["বিক্রয় মূল্য", profile.sellPrice],
    ["মূল্য (ক্রয়)", profile.costPrice],
  ];
  const same = SOURCES.every((s) => profile.terms[s.key] === s.word) && phrases.every(([a, b]) => a === b);
  if (same) return (text) => text;

  const rules = SOURCES.map((s) => {
    const target = profile.terms[s.key];
    const forms = new Map<string, string>([["", target]]);
    for (const suf of s.suffixes) forms.set(suf, derive(target, suf));
    const suffixAlt = [...s.suffixes].sort((a, b) => b.length - a.length).join("|");
    const lookbehind = s.notAfter ? `(?<!${s.notAfter})` : "";
    const re = new RegExp(`${lookbehind}${s.word}(${suffixAlt})?`, "gu");
    return (text: string) => text.replace(re, (_m, suf?: string) => forms.get(suf ?? "") ?? target);
  });

  return (text) => {
    if (!text) return text;
    let out = text;
    // Phrases first, parked behind placeholders so the word rules cannot touch them again.
    const parked: string[] = [];
    for (const [from, to] of phrases) {
      if (out.includes(from)) out = out.split(from).join(`\u0000${parked.push(to) - 1}\u0000`);
    }
    for (const rule of rules) out = rule(out);
    return out.replace(/\u0000(\d+)\u0000/g, (_m, i: string) => parked[Number(i)]);
  };
}

// ---- the account's current type ------------------------------------------------------------

export const SHOP_TYPE_KEY = "hisab-nikash-shop-type";

function readShopType(): string | null {
  try {
    return localStorage.getItem(scopedKey(SHOP_TYPE_KEY));
  } catch {
    return null;
  }
}

/** Outside React (the store): the profile of the signed-in account right now. */
export function currentProfile(): BusinessProfile {
  return PROFILES[profileKeyFor(readShopType())];
}

function subscribe(onChange: () => void): () => void {
  window.addEventListener("storage", onChange);
  return () => window.removeEventListener("storage", onChange);
}

/** The stored onboarding type of the signed-in account (updates when another device changes it). */
export function useShopType(): string | null {
  return useSyncExternalStore(subscribe, readShopType, () => null);
}

const TRANSLATORS = new Map<ProfileKey, Translator>();
export function translatorFor(profile: BusinessProfile): Translator {
  let t = TRANSLATORS.get(profile.key);
  if (!t) {
    t = makeTranslator(profile);
    TRANSLATORS.set(profile.key, t);
  }
  return t;
}

/** `p`: the profile (nav, icons, flags). `v(text)`: text in the shop's words -> this account's words. */
export function useBusinessProfile(): { p: BusinessProfile; v: Translator } {
  const shopType = useShopType();
  return useMemo(() => {
    const p = PROFILES[profileKeyFor(shopType)];
    return { p, v: translatorFor(p) };
  }, [shopType]);
}
