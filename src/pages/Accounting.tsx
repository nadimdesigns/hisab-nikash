import { useEffect, useMemo, useState } from "react";
import { useNavigate, useSearchParams } from "react-router-dom";
import AppLayout from "@/components/AppLayout";
import * as SelectPrimitive from "@radix-ui/react-select";
import { Select, SelectContent, SelectItem } from "@/components/ui/select";
import { Skeleton } from "@/components/ui/skeleton";
import { useShop, useShopHydrated } from "@/store/shop";
import { loadPayments, PAYMENTS_KEY, type PaymentEntry } from "@/lib/customerPaymentsLog";
import { currency } from "@/lib/format";
import { typography } from "@/lib/typography";
import { cn } from "@/lib/utils";
import { useBusinessProfile } from "@/lib/businessProfile";
import {
  buildTransactionsList,
  TransactionCard,
  TXN_TYPE_LABEL,
  type AllTxn,
  type AllTxnType,
} from "@/components/TransactionCard";

/** খরচ filter shows the same rows as ক্রয় (purchases are the expense records). */
const EXPENSE_ALIASES: AllTxnType[] = ["Purchase", "Expense"];

export default function Accounting() {
  const { p: profile, v } = useBusinessProfile();
  const { sales, purchases } = useShop();
  const hydrated = useShopHydrated();
  const navigate = useNavigate();
  const [searchParams] = useSearchParams();

  const isPersonal = profile.key === "personal";
  const isSamity = profile.key === "samity";
  const isSalon = profile.key === "salon";
  const isEducation = profile.key === "education";
  const isShopWithEntryTabs = !isPersonal && !isSamity && !isSalon && !isEducation;

  // Legacy links (?tab=payment / ?tab=purchase / ?new=1) now live on /new-sale for shop accounts.
  useEffect(() => {
    if (!isShopWithEntryTabs) return;
    const t = searchParams.get("tab");
    if (t === "payment") {
      navigate("/new-sale?mode=payment", { replace: true });
    } else if (t === "purchase" || searchParams.get("new") === "1") {
      navigate("/new-sale?mode=purchase", { replace: true });
    }
  }, [isShopWithEntryTabs, searchParams, navigate]);

  const [allTypeFilter, setAllTypeFilter] = useState<"all" | AllTxnType>("all");
  const [payments, setPayments] = useState<PaymentEntry[]>(() => loadPayments());

  useEffect(() => {
    const onStorage = (e: StorageEvent) => {
      if (e.key === PAYMENTS_KEY) setPayments(loadPayments());
    };
    window.addEventListener("storage", onStorage);
    return () => window.removeEventListener("storage", onStorage);
  }, []);

  const allTransactionsList = useMemo<AllTxn[]>(
    () =>
      buildTransactionsList({
        sales,
        purchases,
        payments,
        personal: isPersonal,
        samity: isSamity || isSalon || isEducation,
      }),
    [sales, purchases, payments, isPersonal, isSamity, isSalon, isEducation],
  );

  const filteredAllTransactions = useMemo(() => {
    return allTransactionsList.filter((t) => {
      if (allTypeFilter === "all") return true;
      if (allTypeFilter === "Expense") return EXPENSE_ALIASES.includes(t.type);
      return t.type === allTypeFilter;
    });
  }, [allTransactionsList, allTypeFilter]);

  const filterSums = useMemo(() => {
    let allSum = 0;
    let purchaseSum = 0;
    let expenseSum = 0;
    let cashSaleSum = 0;
    let dueSaleSum = 0;
    let paymentSum = 0;

    allTransactionsList.forEach((t) => {
      allSum += t.amount;
      if (t.type === "Purchase") purchaseSum += t.amount;
      if (EXPENSE_ALIASES.includes(t.type)) expenseSum += t.amount;
      if (t.type === "Cash Sale") cashSaleSum += t.amount;
      else if (t.type === "Due Sale") dueSaleSum += t.amount;
      else if (t.type === "New Payment") paymentSum += t.amount;
    });

    return {
      all: allSum,
      Purchase: purchaseSum,
      Expense: expenseSum,
      "Cash Sale": cashSaleSum,
      "Due Sale": dueSaleSum,
      "New Payment": paymentSum,
    };
  }, [allTransactionsList]);

  const getFilterAmountNode = (type: "all" | AllTxnType) => {
    const sum = filterSums[type] ?? 0;
    if (type === "all") {
      return (
        <span className="shrink-0 text-xs sm:text-sm font-bold tabular-nums text-foreground/80">
          {currency(sum)}
        </span>
      );
    }
    const isRevenue = type === "Cash Sale" || type === "New Payment";
    const isOutflow = type === "Purchase" || type === "Expense";
    const prefix = isRevenue ? "+" : isOutflow ? "−" : "";
    return (
      <span
        className={cn(
          "shrink-0 text-xs sm:text-sm font-bold tabular-nums",
          isRevenue
            ? "text-brand-700 dark:text-brand-300"
            : "text-rose-600 dark:text-rose-400",
        )}
      >
        {prefix}
        {currency(sum)}
      </span>
    );
  };

  return (
    <AppLayout title={profile.nav.accounting}>
      <div className="space-y-4">
        <div className="home-card-appear flex items-center gap-2">
          <div
            role="tablist"
            aria-label="হিসাব ও লেনদেন ট্যাব"
            className="flex min-w-0 flex-1 items-stretch gap-1 rounded-full bg-brand-100/60 p-1 dark:bg-brand-500/15"
          >
            <button
              type="button"
              role="tab"
              aria-selected={true}
              className="flex flex-1 shrink-0 items-center justify-center gap-1 rounded-full bg-brand-900 px-3 py-2 text-xs font-semibold text-white shadow-sm sm:py-2.5 sm:text-sm"
            >
              <span className="whitespace-nowrap">সব হিসাব</span>
              <span className="inline-flex h-5 min-w-5 shrink-0 items-center justify-center rounded-full bg-white/25 px-1 text-[11px] font-bold leading-none tabular-nums">
                {allTransactionsList.length}
              </span>
            </button>
          </div>

          <Select
            value={allTypeFilter}
            onValueChange={(val) => setAllTypeFilter(val as "all" | AllTxnType)}
          >
            <SelectPrimitive.Trigger
              aria-label="লেনদেনের ধরন ফিল্টার করুন"
              className="relative inline-flex h-11 w-11 shrink-0 items-center justify-center rounded-full border border-brand-200 bg-gradient-to-br from-brand-100 to-brand-50 transition-colors hover:from-brand-200/70 hover:to-brand-100/70 focus:outline-none focus-visible:ring-2 focus-visible:ring-ring dark:border-brand-500/25 dark:from-brand-500/15 dark:to-brand-500/5"
            >
              <span aria-hidden="true" className="text-base leading-none select-none">⚙️</span>
              {allTypeFilter !== "all" && (
                <span className="absolute right-2 top-2 h-2 w-2 rounded-full bg-brand-600 ring-2 ring-background" />
              )}
            </SelectPrimitive.Trigger>
            <SelectContent align="end" className="min-w-[240px] rounded-2xl p-1.5">
              <SelectItem value="all" className="rounded-xl py-2.5 pr-3">
                <div className="flex w-full min-w-[180px] items-center justify-between gap-4">
                  <span>সব ধরনের লেনদেন</span>
                  {getFilterAmountNode("all")}
                </div>
              </SelectItem>
              <SelectItem value="Purchase" className="rounded-xl py-2.5 pr-3">
                <div className="flex w-full min-w-[180px] items-center justify-between gap-4">
                  <span>{v("ক্রয়")}</span>
                  {getFilterAmountNode("Purchase")}
                </div>
              </SelectItem>
              <SelectItem value="Expense" className="rounded-xl py-2.5 pr-3">
                <div className="flex w-full min-w-[180px] items-center justify-between gap-4">
                  <span>খরচ</span>
                  {getFilterAmountNode("Expense")}
                </div>
              </SelectItem>
              <SelectItem value="Cash Sale" className="rounded-xl py-2.5 pr-3">
                <div className="flex w-full min-w-[180px] items-center justify-between gap-4">
                  <span>{v("নগদ বিক্রি")}</span>
                  {getFilterAmountNode("Cash Sale")}
                </div>
              </SelectItem>
              <SelectItem value="Due Sale" className="rounded-xl py-2.5 pr-3">
                <div className="flex w-full min-w-[180px] items-center justify-between gap-4">
                  <span>{v("বাকি বিক্রি")}</span>
                  {getFilterAmountNode("Due Sale")}
                </div>
              </SelectItem>
              <SelectItem value="New Payment" className="rounded-xl py-2.5 pr-3">
                <div className="flex w-full min-w-[180px] items-center justify-between gap-4">
                  <span>নগদ পেমেন্ট</span>
                  {getFilterAmountNode("New Payment")}
                </div>
              </SelectItem>
            </SelectContent>
          </Select>
        </div>

        <div className="space-y-2">
          {!hydrated ? (
            <ul className="space-y-2">
              {Array.from({ length: 6 }).map((_, i) => (
                <li
                  key={`all-sk-${i}`}
                  className="flex items-center gap-3 rounded-2xl border border-brand-200 bg-gradient-to-br from-brand-100 to-brand-50 px-4 py-[18px] dark:border-brand-500/25 dark:from-brand-500/15 dark:to-brand-500/5"
                >
                  <Skeleton className="h-11 w-11 shrink-0 rounded-[100px] bg-white/60" />
                  <div className="min-w-0 flex-1 space-y-1.5">
                    <Skeleton className="h-4 w-32" />
                    <Skeleton className="h-3 w-24" />
                  </div>
                  <Skeleton className="h-5 w-16" />
                </li>
              ))}
            </ul>
          ) : filteredAllTransactions.length === 0 ? (
            <div
              className={typography(
                "body-muted",
                "home-card-appear rounded-2xl border border-brand-200 bg-gradient-to-br from-brand-100 to-brand-50 py-10 text-center dark:border-brand-500/25 dark:from-brand-500/15 dark:to-brand-500/5",
              )}
            >
              {allTypeFilter === "New Payment"
                ? "এখনও কোনো পেমেন্ট রেকর্ড হয়নি।"
                : "এখনও কোনো লেনদেন নেই।"}
            </div>
          ) : (
            <ul className="space-y-2">
              {filteredAllTransactions.map((t, idx) => (
                <TransactionCard
                  key={t.id}
                  txn={t}
                  typeLabel={v(TXN_TYPE_LABEL[t.type])}
                  delayMs={Math.min(idx, 12) * 45 + 100}
                />
              ))}
            </ul>
          )}

          <div className="flex items-center justify-between px-1 pt-2">
            <p className={typography("body-muted")}>
              {allTransactionsList.length}টি লেনদেনের মধ্যে {filteredAllTransactions.length}টি
            </p>
          </div>
        </div>
      </div>
    </AppLayout>
  );
}
