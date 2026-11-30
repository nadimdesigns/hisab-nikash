import { describe, expect, it } from "vitest";
import { PROFILES, makeTranslator, profileKeyFor } from "../businessProfile";

const v = (key: keyof typeof PROFILES) => makeTranslator(PROFILES[key]);

describe("business profile wording", () => {
  it("maps the onboarding choice to a vocabulary (unknown = plain shop)", () => {
    // Every shop type has the same words and icons.
    for (const t of ["grocery", "pharmacy", "tea_stall", "raw_market", "other"]) expect(profileKeyFor(t)).toBe("retail");
    expect(profileKeyFor("samity")).toBe("samity");
    expect(profileKeyFor("other")).toBe("retail");
    expect(profileKeyFor(null)).toBe("retail");
    expect(profileKeyFor("something-new")).toBe("retail");
  });

  it("leaves a shop's own words untouched", () => {
    const t = v("retail");
    for (const s of ["নগদ বিক্রি", "কাস্টমারের নাম", "পণ্য যোগ করুন", "ক্রয় / খরচ", "বিক্রয় মূল্য", "মোট বাকি"]) expect(t(s)).toBe(s);
    expect(v("retail")("স্টকে আছে মাত্র")).toBe("স্টকে আছে মাত্র");
  });

  it("speaks the school's words", () => {
    const t = v("education");
    expect(t("কাস্টমারের নাম")).toBe("শিক্ষার্থীর নাম");
    expect(t("নতুন কাস্টমার")).toBe("নতুন শিক্ষার্থী");
    expect(t("বাকি বিক্রি")).toBe("বকেয়া ফি আদায়");
    expect(t("বিক্রির ধরন")).toBe("ফি আদায়ের ধরন");
    expect(t("পণ্য যোগ করুন")).toBe("ফি যোগ করুন");
    expect(t("বিক্রিতে যোগ")).toBe("ফি আদায়ে যোগ");
    expect(t("ক্রয় / খরচ")).toBe("খরচ");
  });

  it("speaks a samity's words", () => {
    const t = v("samity");
    expect(t("কাস্টমার নির্বাচন")).toBe("সদস্য নির্বাচন");
    expect(t("কাস্টমারদের")).toBe("সদস্যদের");
    expect(t("পাইকারের নাম")).toBe("খাতের নাম");
    expect(t("নগদ বিক্রি")).toBe("নগদ আদায়");
    expect(t("মোট বাকি")).toBe("মোট বকেয়া");
  });

  it("does not mistake the selling price (বিক্রয়) for a purchase (ক্রয়)", () => {
    expect(v("service")("বিক্রয় মূল্য")).toBe("সেবার মূল্য");
    expect(v("service")("ক্রয়")).toBe("খরচ");
    expect(v("service")("বিক্রয়ের তথ্য")).toBe("বিক্রয়ের তথ্য"); // not one of the words, stays
  });

  it("leaves other text and customer-entered names alone", () => {
    const t = v("salon");
    expect(t("সাম্প্রতিক লেনদেন")).toBe("সাম্প্রতিক লেনদেন");
    expect(t("")).toBe("");
    expect(t("পণ্য")).toBe("সেবা");
  });

  it("every profile has complete nav labels, icons and terms", () => {
    for (const p of Object.values(PROFILES)) {
      for (const x of Object.values(p.nav)) expect(x.length).toBeGreaterThan(0);
      for (const x of Object.values(p.terms)) expect(x.length).toBeGreaterThan(0);
      for (const x of [p.icons.home, p.icons.items, p.icons.accounting, p.icons.people]) expect(x.length).toBeGreaterThan(0);
    }
  });
});
