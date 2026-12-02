import { useEffect, useMemo, useState } from "react";
import { useNavigate, useSearchParams } from "react-router-dom";
import AppLayout from "@/components/AppLayout";
import { Skeleton } from "@/components/ui/skeleton";
import { useShop, useShopHydrated } from "@/store/shop";
import { loadPayments, PAYMENTS_KEY, type PaymentEntry } from "@/lib/customerPaymentsLog";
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

type FilterTabKey = "all" | "Cash Sale" | "Due Sale" | "New Payment" | "Purchase";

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

  const [allTypeFilter, setAllTypeFilter] = useState<FilterTabKey>("all");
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
      if (allTypeFilter === "Purchase") return EXPENSE_ALIASES.includes(t.type);
      return t.type === allTypeFilter;
    });
  }, [allTransactionsList, allTypeFilter]);

  const filterCounts = useMemo<Record<FilterTabKey, number>>(() => {
    let cashSale = 0;
    let dueSale = 0;
    let payment = 0;
    let purchase = 0;

    allTransactionsList.forEach((t) => {
      if (EXPENSE_ALIASES.includes(t.type)) purchase += 1;
      else if (t.type === "Cash Sale") cashSale += 1;
      else if (t.type === "Due Sale") dueSale += 1;
      else if (t.type === "New Payment") payment += 1;
    });

    return {
      all: allTransactionsList.length,
      "Cash Sale": cashSale,
      "Due Sale": dueSale,
      "New Payment": payment,
      Purchase: purchase,
    };
  }, [allTransactionsList]);

  const filterTabs: { id: FilterTabKey; label: string; rose?: boolean }[] = [
    { id: "all", label: "সব হিসাব" },
    { id: "Cash Sale", label: isSamity ? "চাঁদা জমা" : v("নগদ বিক্রি") },
    ...(!isPersonal && !isSamity
      ? [
          { id: "Due Sale" as const, label: v("বাকি বিক্রি"), rose: true },
          { id: "New Payment" as const, label: "টাকা জমা" },
        ]
      : []),
    { id: "Purchase", label: v("ক্রয় / খরচ"), rose: true },
  ];

  const isRoseActive = allTypeFilter === "Due Sale" || allTypeFilter === "Purchase";

  return (
    <AppLayout title={profile.nav.accounting}>
      <div className="space-y-4">
        <div
          role="tablist"
          aria-label="হিসাব ও লেনদেন ফিল্টার ট্যাব"
          className={cn(
            "home-card-appear flex items-center gap-1 overflow-x-auto rounded-full p-1 transition-colors [scrollbar-width:none] [&::-webkit-scrollbar]:hidden",
            isRoseActive
              ? "bg-rose-100/70 dark:bg-rose-500/15"
              : "bg-brand-100/60 dark:bg-brand-500/15",
          )}
        >
          {filterTabs.map((tab) => {
            const active = allTypeFilter === tab.id;
            const count = filterCounts[tab.id];
            return (
              <button
                key={tab.id}
                type="button"
                role="tab"
                aria-selected={active}
                onClick={() => setAllTypeFilter(tab.id)}
                className={cn(
                  "flex shrink-0 items-center justify-center gap-1.5 whitespace-nowrap rounded-full px-3.5 py-2 text-xs font-semibold transition-colors sm:py-2.5 sm:text-sm",
                  active
                    ? tab.rose
                      ? "bg-rose-600 text-white shadow-sm"
                      : "bg-brand-900 text-white shadow-sm"
                    : "text-foreground/75 hover:text-foreground",
                )}
              >
                <span>{tab.label}</span>
                <span
                  className={cn(
                    "inline-flex h-5 min-w-5 shrink-0 items-center justify-center rounded-full px-1 text-[11px] font-bold leading-none tabular-nums",
                    active
                      ? "bg-white/25 text-white"
                      : "bg-foreground/10 text-foreground/75",
                  )}
                >
                  {count}
                </span>
              </button>
            );
          })}
        </div>

        <div className="space-y-2">
          {!hydrated ? (
            <ul className="space-y-2">
              {Array.from({ length: 6 }).map((_, i) => (
                <li
                  key={`all-sk-${i}`}
                  className="flex items-center gap-3 rounded-2xl border border-brand-200 bg-gradient-to-br from-brand-100 to-brand-50 px-4 py-[18px] dark:border-brand-500/[0.125] dark:from-brand-500/15 dark:to-brand-500/5"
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
                "home-card-appear rounded-2xl border border-brand-200 bg-gradient-to-br from-brand-100 to-brand-50 py-10 text-center dark:border-brand-500/[0.125] dark:from-brand-500/15 dark:to-brand-500/5",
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
                  typeLabel={isSamity && t.type === "Cash Sale" ? "চাঁদা জমা" : v(TXN_TYPE_LABEL[t.type])}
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
