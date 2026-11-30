import { describe, expect, it } from "vitest";
import { savingsOf } from "../../components/SavingsPanel";

describe("savings = all income - all expenses", () => {
  it("adds up cash income and subtracts the expenses", () => {
    const r = savingsOf(
      [{ total: 25000, saleType: "cash" }, { total: 5000, saleType: "cash" }],
      [{ total: 12000 }, { total: 3000 }],
    );
    expect(r).toEqual({ income: 30000, expense: 15000, savings: 15000 });
  });

  it("counts only what was received of a due entry, and can be negative", () => {
    const r = savingsOf([{ total: 1000, saleType: "credit", amountPaid: 200 }, { total: 100, saleType: "credit" }], [{ total: 900 }]);
    expect(r).toEqual({ income: 200, expense: 900, savings: -700 });
  });

  it("is zero with no entries", () => {
    expect(savingsOf([], [])).toEqual({ income: 0, expense: 0, savings: 0 });
  });
});
