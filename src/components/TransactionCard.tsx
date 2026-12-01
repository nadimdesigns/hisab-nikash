import { format } from "date-fns";
import type { Purchase, Sale } from "@/store/shop";
import type { PaymentEntry } from "@/lib/customerPaymentsLog";
import { currency } from "@/lib/format";
import { cn } from "@/lib/utils";

export type AllTxnType = "Cash Sale" | "Due Sale" | "New Payment" | "Purchase" | "Expense";

export type AllTxn = {
  id: string;
  type: AllTxnType;
  date: string;
  reference: string;
  summary: string;
  amount: number;
};

/** Bangla labels for transaction types (English values kept for filtering). */
export const TXN_TYPE_LABEL: Record<AllTxnType, string> = {
  "Cash Sale": "নগদ বিক্রি",
  "Due Sale": "বাকি বিক্রি",
  "New Payment": "নগদ পেমেন্ট",
  "Purchase": "ক্রয়",
  "Expense": "খরচ",
};

/**
 * Builds the unified transaction list shared by the Accounting ("হিসাব") page
 * and the Home ("সাম্প্রতিক লেনদেন") section so both screens always show
 * identical titles, badges, amounts, and subtitles.
 */
export function buildTransactionsList({
  sales,
  purchases,
  payments,
  personal,
  samity = false,
}: {
  sales: Sale[];
  purchases: Purchase[];
  payments: PaymentEntry[];
  personal: boolean;
  samity?: boolean;
}): AllTxn[] {
  const rows: AllTxn[] = [];
  sales.forEach((s) => {
    const isCredit = s.saleType === "credit";
    const itemNames = s.items.map((it) => it.name.trim()).filter(Boolean).join(", ");
    rows.push({
      id: `sale-${s.id}`,
      type: isCredit ? "Due Sale" : "Cash Sale",
      date: s.date,
      reference: personal ? itemNames || s.customer || "—" : s.customer || "—",
      summary: samity && itemNames ? itemNames : `${s.items.length}টি আইটেম`,
      amount: s.total,
    });
  });
  purchases.forEach((p) => {
    const itemNames = p.items.map((it) => it.name.trim()).filter(Boolean).join(", ");
    const supplier = p.supplier.trim();
    rows.push({
      id: `purchase-${p.id}`,
      type: "Purchase",
      date: p.date,
      reference: personal ? itemNames || supplier || "—" : supplier || "—",
      summary:
        samity && itemNames
          ? itemNames
          : personal && supplier && supplier !== itemNames
            ? supplier
            : `${p.items.length}টি আইটেম`,
      amount: p.total,
    });
  });
  payments.forEach((pay) => {
    rows.push({
      id: `payment-${pay.id}`,
      type: "New Payment",
      date: pay.date,
      reference: pay.customer || "অন্যান্য",
      summary: pay.note ? `পেমেন্ট · ${pay.note}` : "নগদ পেমেন্ট",
      amount: pay.amount,
    });
  });
  return rows.sort((a, b) => new Date(b.date).getTime() - new Date(a.date).getTime());
}

/** Shared transaction row card used in Accounting ("সব হিসাব") and Home ("সাম্প্রতিক লেনদেন"). */
export function TransactionCard({
  txn,
  typeLabel,
  delayMs = 0,
}: {
  txn: AllTxn;
  typeLabel: string;
  delayMs?: number;
}) {
  const isRevenue = txn.type === "Cash Sale" || txn.type === "New Payment";
  const isOutflow = txn.type === "Purchase" || txn.type === "Expense";
  const emoji =
    txn.type === "Cash Sale"
      ? "💵"
      : txn.type === "New Payment"
        ? "💰"
        : txn.type === "Due Sale"
          ? "⏳"
          : "🧾";

  return (
    <li
      style={{ animationDelay: `${delayMs}ms` }}
      className={cn(
        "home-card-appear group flex items-center gap-3 rounded-2xl border px-4 py-[18px] transition-all duration-200 hover:-translate-y-0.5 active:scale-[0.98] sm:px-5 sm:py-[22px]",
        isRevenue
          ? "border-brand-200 bg-gradient-to-br from-brand-100 to-brand-50 dark:border-brand-500/[0.125] dark:from-brand-500/15 dark:to-brand-500/5"
          : "border-rose-200 bg-gradient-to-br from-rose-100 to-rose-50 dark:border-rose-500/[0.125] dark:from-rose-500/15 dark:to-rose-500/5",
      )}
    >
      <span
        aria-hidden="true"
        className="flex h-11 w-11 shrink-0 items-center justify-center rounded-[100px] bg-white/60 text-xl leading-none select-none transition-transform duration-200 group-hover:scale-110 group-active:scale-95 dark:bg-white/10"
      >
        {emoji}
      </span>

      <div className="min-w-0 flex-1">
        <div className="flex items-center justify-between gap-2">
          <div className="flex min-w-0 items-center gap-[6px]">
            <span className="truncate text-sm font-semibold text-foreground">
              {txn.reference}
            </span>
            <span
              className={cn(
                "inline-flex shrink-0 items-center whitespace-nowrap rounded-full px-2 py-0.5 text-[11px] font-semibold text-white",
                isRevenue ? "bg-brand-600" : "bg-rose-600",
              )}
            >
              {typeLabel}
            </span>
          </div>
          <span
            className={cn(
              "shrink-0 text-sm font-bold tabular-nums",
              isRevenue
                ? "text-brand-700 dark:text-brand-300"
                : "text-rose-600 dark:text-rose-400",
            )}
          >
            {isRevenue ? "+" : isOutflow ? "−" : ""}
            {currency(txn.amount)}
          </span>
        </div>

        <div className="mt-1 flex items-center text-xs text-muted-foreground">
          <span className="truncate">
            {txn.summary} · {format(new Date(txn.date), "MMM d, yyyy")}
          </span>
        </div>
      </div>
    </li>
  );
}
