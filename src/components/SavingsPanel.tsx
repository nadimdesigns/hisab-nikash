import { useMemo } from "react";
import { useShop } from "@/store/shop";
import { currency } from "@/lib/format";
import { typography } from "@/lib/typography";
import { cn } from "@/lib/utils";

/** Money in and out of a personal / family account: all income - all expenses = savings. Income is what was
 *  actually received (a due entry counts what has been paid); expenses are the recorded খরচ. */
export function savingsOf(
  sales: { total: number; amountPaid?: number; saleType?: "cash" | "credit" }[],
  purchases: { total: number }[],
): { income: number; expense: number; savings: number } {
  const income = sales.reduce((s, x) => s + (x.saleType === "credit" ? (x.amountPaid ?? 0) : x.total), 0);
  const expense = purchases.reduce((s, p) => s + p.total, 0);
  return { income, expense, savings: income - expense };
}

export default function SavingsPanel({ className }: { className?: string }) {
  const sales = useShop((s) => s.sales);
  const purchases = useShop((s) => s.purchases);
  const { income, expense, savings } = useMemo(() => savingsOf(sales, purchases), [sales, purchases]);
  const positive = savings >= 0;

  return (
    <div
      className={cn(
        "home-hero-appear w-full max-w-xl overflow-hidden rounded-3xl border p-5 sm:p-6",
        positive
          ? "border-emerald-200 bg-gradient-to-br from-emerald-100 to-emerald-50 dark:border-emerald-500/[0.125] dark:from-emerald-500/15 dark:to-emerald-500/5"
          : "border-rose-200 bg-gradient-to-br from-rose-100 to-rose-50 dark:border-rose-500/[0.125] dark:from-rose-500/15 dark:to-rose-500/5",
        className,
      )}
    >
      <div className="space-y-3">
        <div className="flex items-center justify-between gap-3">
          <span className={typography("body")}>মোট আয়</span>
          <span className="text-base font-semibold tabular-nums text-emerald-700 dark:text-emerald-300">{currency(income)}</span>
        </div>
        <div className="flex items-center justify-between gap-3">
          <span className={typography("body")}>মোট খরচ</span>
          <span className="text-base font-semibold tabular-nums text-rose-600 dark:text-rose-300">− {currency(expense)}</span>
        </div>
        <div className="border-t border-black/10 pt-3 dark:border-white/15">
          <div className="flex items-center justify-between gap-3">
            <span className={typography("body-strong")}>সঞ্চয়</span>
            <span
              className={cn(
                "text-2xl font-bold tabular-nums",
                positive ? "text-emerald-700 dark:text-emerald-300" : "text-rose-600 dark:text-rose-300",
              )}
            >
              {currency(savings)}
            </span>
          </div>
        </div>
      </div>
    </div>
  );
}
