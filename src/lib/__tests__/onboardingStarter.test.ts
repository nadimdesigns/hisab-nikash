import { describe, expect, it } from "vitest";
import { STARTER_ITEMS, seedCustomShopProducts, starterItems, type ShopType } from "../onboardingData";

describe("starter items for a new account (4 categories x 3 items)", () => {
  const types = Object.keys(STARTER_ITEMS) as ShopType[];

  it("every type starts with exactly 12 items in 4 categories of 3", () => {
    expect(types.length).toBeGreaterThanOrEqual(9);
    for (const type of types) {
      const items = starterItems(type);
      expect(items, type).toHaveLength(12);
      const byCategory = new Map<string, number>();
      for (const i of items) byCategory.set(i.category, (byCategory.get(i.category) ?? 0) + 1);
      expect([...byCategory.values()], type).toEqual([3, 3, 3, 3]);
    }
  });

  it("items are usable: unique ids and names, a price, and the sell price is not below the cost", () => {
    for (const type of types) {
      const items = starterItems(type);
      expect(new Set(items.map((i) => i.id)).size, type).toBe(12);
      expect(new Set(items.map((i) => i.name)).size, type).toBe(12);
      for (const i of items) {
        expect(i.sellPrice, `${type} ${i.name}`).toBeGreaterThan(0);
        expect(i.sellPrice, `${type} ${i.name}`).toBeGreaterThanOrEqual(i.costPrice);
        expect(i.initialStock, `${type} ${i.name}`).toBeGreaterThan(0);
      }
    }
  });

  it("an unknown type falls back to the plain shop items", () => {
    expect(starterItems("nope" as ShopType)).toEqual(STARTER_ITEMS.other);
  });

  it("a new account's shop store gets the 12 items and its type", () => {
    seedCustomShopProducts(starterItems("pharmacy"), "pharmacy", "new-user");
    const store = JSON.parse(localStorage.getItem("acct:new-user:dokan-store-v1") ?? "{}");
    expect(store.state.products).toHaveLength(12);
    expect(new Set(store.state.products.map((p: { category: string }) => p.category)).size).toBe(4);
    expect(localStorage.getItem("acct:new-user:hisab-nikash-shop-type")).toBe("pharmacy");
  });
});
