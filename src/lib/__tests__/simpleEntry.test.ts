import { beforeEach, describe, expect, it } from "vitest";

describe("free-text entries (personal / family accounts)", () => {
  beforeEach(() => {
    localStorage.clear();
    localStorage.setItem("hisab-nikash-active-account", "u1");
  });

  it("records an entry that has no product behind it when the account does not count stock", async () => {
    localStorage.setItem("acct:u1:hisab-nikash-shop-type", "personal");
    const { useShop } = await import("@/store/shop");
    useShop.setState({ products: [], sales: [], purchases: [] });
    const sale = useShop.getState().recordSale({
      customer: "অজানা",
      items: [{ productId: "entry:বেতন", name: "বেতন", qty: 1, unitPrice: 25000, unitCost: 0 }],
      saleType: "cash",
    });
    expect(sale).not.toBeNull();
    expect(sale?.total).toBe(25000);
    expect(useShop.getState().sales).toHaveLength(1);
  });

  it("a shop still refuses an item that is not in stock", async () => {
    localStorage.setItem("acct:u1:hisab-nikash-shop-type", "grocery");
    const { useShop } = await import("@/store/shop");
    useShop.setState({ products: [], sales: [], purchases: [] });
    const sale = useShop.getState().recordSale({
      customer: "রহিম",
      items: [{ productId: "nope", name: "চাল", qty: 1, unitPrice: 76, unitCost: 68 }],
      saleType: "cash",
    });
    expect(sale).toBeNull();
  });
});
