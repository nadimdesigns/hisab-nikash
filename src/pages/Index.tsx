import { lazy, Suspense, useEffect, useMemo, useState, type ReactNode } from "react";
import { startOfDay, startOfMonth } from "date-fns";
import AppLayout from "@/components/AppLayout";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { Skeleton } from "@/components/ui/skeleton";
import { Link } from "react-router-dom";
import { useShop, useShopHydrated } from "@/store/shop";
import { bnNumber, currency, currencyCompact, formatDate } from "@/lib/format";
import { Badge } from "@/components/ui/badge";
import { typography } from "@/lib/typography";
import { cn } from "@/lib/utils";
import { unitLabel } from "@/lib/copy";
import { BalanceCard } from "@/components/BalanceCard";
import { HomePeriod, periodStart, useHomePeriod } from "@/store/homePeriod";
import { useBusinessProfile } from "@/lib/businessProfile";
import { loadPayments, PAYMENTS_KEY, type PaymentEntry } from "@/lib/customerPaymentsLog";
import { buildTransactionsList, TransactionCard, TXN_TYPE_LABEL } from "@/components/TransactionCard";
import { getPrimaryNavItems } from "@/lib/primaryNav";
import { TakaCoinIcon } from "@/components/TakaCoinIcon";

const SalesChart = lazy(() => import("@/components/SalesChart"));

/** Labels for the selected period: "আজকের বিক্রি", "এই মাসের লাভ" ... */
const PERIOD_PREFIX: Record<HomePeriod, string> = {
  today: "আজকের",
  all: "সকল",
  month: "এই মাসের",
  year: "এই বছরের",
};

const Index = () => {
  const { p, v } = useBusinessProfile();
  const personal = p.key === "personal"; // savings = income - expenses
  const samity = p.key === "samity"; // group funding & savings society
  const salon = p.key === "salon"; // salon / parlour management
  const education = p.key === "education"; // school / coaching / madrasa
  const { products, sales, purchases } = useShop();
  const hydrated = useShopHydrated();
  const [payments, setPayments] = useState<PaymentEntry[]>(() => loadPayments());
  // Shared across pages in this app session (see src/store/homePeriod.ts); defaults to "এই মাস".
  const period = useHomePeriod((s) => s.period);
  const setPeriod = useHomePeriod((s) => s.setPeriod);

  useEffect(() => {
    const onStorage = (e: StorageEvent) => {
      if (e.key === PAYMENTS_KEY) setPayments(loadPayments());
    };
    window.addEventListener("storage", onStorage);
    return () => window.removeEventListener("storage", onStorage);
  }, []);

  // Everything dated on this page is limited to the selected period (the current day/week/month/year).
  const stats = useMemo(() => {
    const start = periodStart(period);
    const inPeriod = (date: string) => new Date(date).getTime() >= start;

    const inventoryValue = products.reduce((s, m) => s + m.stock * m.costPrice, 0);
    const lowStock = products.filter((m) => m.stock <= m.reorderLevel);

    const periodSales = sales.filter((s) => inPeriod(s.date));
    const periodRevenue = periodSales.reduce((s, x) => s + x.total, 0);
    const periodProfit = periodSales.reduce((s, x) => s + (x.total - x.cost), 0);
    const periodDue = periodSales.reduce((s, x) => s + (x.saleType === "credit" ? x.total - (x.amountPaid ?? 0) : 0), 0);

    // Period income/expense/net for the balance card (Hisab-Kitab style).
    const periodIncome = periodSales.reduce(
      (s, x) => s + (x.saleType === "credit" ? (x.amountPaid ?? 0) : x.total),
      0
    );
    const periodPurchases = purchases.filter((p) => inPeriod(p.date));
    const periodPayments = payments.filter((pay) => inPeriod(pay.date));
    const periodExpense = periodPurchases.reduce((s, p) => s + p.total, 0);
    const periodNet = periodIncome - periodExpense;

    // Recent activity: exact same unified list & cards as the Accounting ("হিসাব") page.
    const recent = buildTransactionsList({
      sales: periodSales,
      purchases: periodPurchases,
      payments: periodPayments,
      personal,
      samity: samity || salon || education,
    }).slice(0, 5);

    // Best selling products of the period by qty sold
    const tally = new Map<string, { name: string; qty: number; revenue: number }>();
    periodSales.forEach((s) => {
      s.items.forEach((it) => {
        const cur = tally.get(it.productId) ?? { name: it.name, qty: 0, revenue: 0 };
        cur.qty += it.qty;
        cur.revenue += it.qty * it.unitPrice;
        tally.set(it.productId, cur);
      });
    });
    const bestSelling = Array.from(tally.entries())
      .map(([id, v]) => ({ id, ...v }))
      .sort((a, b) => b.qty - a.qty)
      .slice(0, 5);

    // Top contributing members for samity (group funding) accounts
    const memberTally = new Map<string, { name: string; count: number; total: number }>();
    periodSales.forEach((s) => {
      const m = s.customer.trim();
      if (!m || m === "অজানা") return;
      const key = m.toLowerCase();
      const cur = memberTally.get(key) ?? { name: m, count: 0, total: 0 };
      cur.count += 1;
      cur.total += s.total;
      memberTally.set(key, cur);
    });
    const topMembers = Array.from(memberTally.entries())
      .map(([id, v]) => ({ id, ...v }))
      .sort((a, b) => b.total - a.total)
      .slice(0, 5);
    const activeMembers = memberTally.size;

    return {
      inventoryValue,
      lowStock,
      bestSelling,
      topMembers,
      activeMembers,
      periodRevenue,
      periodProfit,
      periodDue,
      periodCount: periodSales.length,
      periodIncome,
      periodExpense,
      periodNet,
      recent,
    };
  }, [products, sales, purchases, payments, period, personal, samity, salon, education]);

  // Sales chart: one bar per day of the period ("এই বছর" and "সকল হিসাব": one bar per month), up to today.
  const chartData = useMemo(() => {
    const now = new Date();
    const yearly = period === "year" || period === "all";
    const key = (d: Date) => (yearly ? d.getFullYear() * 12 + d.getMonth() : startOfDay(d).getTime());
    // "সকল হিসাব" starts from the month of the first sale (or the current month when there are none).
    const start =
      period === "all"
        ? startOfMonth(sales.reduce((min, s) => Math.min(min, new Date(s.date).getTime()), now.getTime())).getTime()
        : periodStart(period, now);
    const cursor = new Date(start);
    const buckets: { date: string; revenue: number }[] = [];
    const index = new Map<number, number>();
    while (key(cursor) <= key(now)) {
      index.set(key(cursor), buckets.length);
      buckets.push({ date: formatDate(cursor, yearly ? "MMM yy" : "d MMM"), revenue: 0 });
      if (yearly) cursor.setMonth(cursor.getMonth() + 1, 1);
      else cursor.setDate(cursor.getDate() + 1);
    }
    sales.forEach((s) => {
      const d = new Date(s.date);
      if (d.getTime() < start || d.getTime() > now.getTime()) return;
      const i = index.get(key(d));
      if (i !== undefined) buckets[i].revenue += s.total;
    });
    return buckets;
  }, [sales, period]);

  return (
    <AppLayout title={p.nav.home}>
      <div className="space-y-4">
        {/* Time period filter pills (Hisab-Kitab style) */}
        <div className="flex gap-2 overflow-x-auto pb-0.5">
          {([
            { k: "all", l: "সকল হিসাব" },
            { k: "today", l: "আজ" },
            { k: "month", l: "এই মাস" },
            { k: "year", l: "এই বছর" },
          ] as const).map(({ k, l }, idx) => (
            <button
              key={k}
              type="button"
              onClick={() => setPeriod(k)}
              style={{ animationDelay: `${idx * 40}ms` }}
              className={cn(
                "home-card-appear shrink-0 rounded-full px-4 py-1.5 text-[13px] font-medium transition-all duration-200 active:scale-95 focus:outline-none focus-visible:ring-2 focus-visible:ring-ring",
                period === k
                  ? "bg-brand-900 text-white"
                  : "border border-brand-200 bg-gradient-to-br from-brand-100 to-brand-50 text-brand-900 hover:from-brand-200/70 hover:to-brand-100/70 dark:border-brand-500/[0.125] dark:from-brand-500/15 dark:to-brand-500/5 dark:text-brand-200"
              )}
            >
              {l}
            </button>
          ))}
        </div>

        {/* Hero Section: Credit Card on Left + Quick Actions on Right (on Desktop) */}
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-3.5 lg:gap-5 items-stretch">
          <div className="lg:col-span-5 flex justify-center lg:justify-start">
            {hydrated ? (
              <BalanceCard
                net={stats.periodNet}
                income={stats.periodIncome}
                expense={stats.periodExpense}
                title={samity ? "সমিতি তহবিল" : salon ? "সেলুন ক্যাশবক্স" : education ? "প্রতিষ্ঠান তহবিল" : undefined}
                subtitle={samity ? "মোট ফান্ড · ট্যাপ" : salon ? "নিট আয় · ট্যাপ" : education ? "নিট ব্যালেন্স · ট্যাপ" : undefined}
                incomeLabel={samity ? "মোট জমা" : salon ? "মোট বিল" : education ? "ফি আদায়" : undefined}
                expenseLabel={samity ? "উত্তোলন" : salon ? "সেলুন খরচ" : education ? "প্রতিষ্ঠান খরচ" : undefined}
              />
            ) : (
              <BalanceCardSkeleton />
            )}
          </div>

          <div className="lg:col-span-7">
            {personal || samity || salon || education ? (
              <div className="grid grid-cols-2 gap-2.5 sm:gap-3 md:gap-4 h-full">
                {getPrimaryNavItems(p)
                  .filter((item) => item.id !== "home")
                  .map((item, idx) => (
                    <QuickAction
                      key={item.id}
                      icon={item.coin ? <TakaCoinIcon size={24} /> : (item.emoji ?? "৳")}
                      label={item.title}
                      to={item.url}
                      tint={!salon && !education && item.id === "items" ? "rose" : "brand"}
                      delay={100 + idx * 50}
                    />
                  ))}
              </div>
            ) : (
              <div className="grid grid-cols-3 gap-2.5 sm:gap-3 md:gap-4 h-full">
                <QuickAction icon={p.icons.sale ?? "🛒"} label={v("নতুন বিক্রি")} to="/new-sale" tint="brand" delay={100} />
                <QuickAction icon="👤" label={v("নতুন কাস্টমার")} to="/customers?new=1" tint="brand" delay={150} />
                <QuickAction icon="🧾" label="খরচ যোগ করুন" to="/new-sale?mode=purchase" tint="rose" delay={200} />
                <QuickAction icon="⏳" label={v("বাকি বিক্রি")} to="/new-sale?mode=credit" tint="rose" delay={250} />
                <QuickAction icon="💰" label="টাকা জমা" to="/new-sale?mode=payment" tint="brand" delay={300} />
                <QuickAction icon={p.icons.items} label={v("পণ্য যোগ")} to="/stocks?new=1" tint="brand" delay={350} />
              </div>
            )}
          </div>
        </div>

        {/* Recent activity (synced with the Accounting "হিসাব" page cards) */}
        <section className="pt-[20px]">
          <div className="mb-2 flex items-center justify-between">
            <h2 className="text-base font-bold">সাম্প্রতিক লেনদেন</h2>
            <Link to="/accounting" className="text-[13px] font-medium text-brand-600 hover:underline">সব দেখুন</Link>
          </div>
          {!hydrated ? (
            <Skeleton className="h-[76px] w-full rounded-2xl" />
          ) : stats.recent.length === 0 ? (
            <div className="home-card-appear rounded-2xl border border-dashed border-border p-4 text-center text-sm text-muted-foreground">
              এই সময়ে কোনো লেনদেন নেই।
            </div>
          ) : (
            <ul className="space-y-2">
              {stats.recent.map((t, idx) => (
                <TransactionCard
                  key={t.id}
                  txn={t}
                  typeLabel={v(TXN_TYPE_LABEL[t.type])}
                  delayMs={Math.min(idx, 5) * 45 + 100}
                />
              ))}
            </ul>
          )}
        </section>

        <div className="grid grid-cols-2 gap-2.5 pt-[20px] sm:gap-3 md:gap-4 lg:grid-cols-4">
          {hydrated ? (
            samity ? (
              <>
                <StatCard emoji="💵" gradient="brand" label={`${PERIOD_PREFIX[period]} জমা`} value={currencyCompact(stats.periodIncome)} delay={340} />
                <StatCard emoji="🏦" gradient="brand" label="নিট তহবিল" value={currencyCompact(stats.periodNet)} delay={400} />
                <StatCard emoji="💸" gradient="rose" label={`${PERIOD_PREFIX[period]} উত্তোলন`} value={currencyCompact(stats.periodExpense)} tone={stats.periodExpense > 0 ? "warn" : "ok"} delay={460} />
                <StatCard emoji="🤝" gradient="brand" label="সক্রিয় সদস্য" value={bnNumber(stats.activeMembers)} delay={520} />
              </>
            ) : salon ? (
              <>
                <StatCard emoji="🧾" gradient="brand" label={`${PERIOD_PREFIX[period]} বিল`} value={currencyCompact(stats.periodRevenue)} delay={340} />
                <StatCard emoji="📈" gradient="brand" label={`${PERIOD_PREFIX[period]} নিট আয়`} value={currencyCompact(stats.periodNet)} delay={400} />
                <StatCard emoji="💸" gradient="rose" label={`${PERIOD_PREFIX[period]} খরচ`} value={currencyCompact(stats.periodExpense)} tone={stats.periodExpense > 0 ? "warn" : "ok"} delay={460} />
                <StatCard emoji="💇" gradient="brand" label="মোট সার্ভিস" value={bnNumber(stats.periodCount)} delay={520} />
              </>
            ) : education ? (
              <>
                <StatCard emoji="🎓" gradient="brand" label={`${PERIOD_PREFIX[period]} ফি আদায়`} value={currencyCompact(stats.periodRevenue)} delay={340} />
                <StatCard emoji="📈" gradient="brand" label={`${PERIOD_PREFIX[period]} নিট ব্যালেন্স`} value={currencyCompact(stats.periodNet)} delay={400} />
                <StatCard emoji="💸" gradient="rose" label={`${PERIOD_PREFIX[period]} খরচ`} value={currencyCompact(stats.periodExpense)} tone={stats.periodExpense > 0 ? "warn" : "ok"} delay={460} />
                <StatCard emoji="🧑‍🎓" gradient="brand" label="সক্রিয় শিক্ষার্থী" value={bnNumber(stats.activeMembers)} delay={520} />
              </>
            ) : (
              <>
                <StatCard emoji="💵" gradient="brand" label={`${PERIOD_PREFIX[period]} ${v("বিক্রি")}`} value={currencyCompact(stats.periodRevenue)} delay={340} />
                <StatCard emoji="📈" gradient="brand" label={`${PERIOD_PREFIX[period]} ${p.profit}`} value={currencyCompact(personal ? stats.periodNet : stats.periodProfit)} delay={400} />
                {p.tracksStock ? (
                  <>
                    <StatCard emoji="📦" gradient="brand" label="স্টকের মূল্য" value={currencyCompact(stats.inventoryValue)} delay={460} />
                    <StatCard emoji="⚠️" gradient="rose" label="কম স্টক" value={bnNumber(stats.lowStock.length)} tone={stats.lowStock.length > 0 ? "warn" : "ok"} delay={520} />
                  </>
                ) : (
                  <>
                    {personal ? (
                      <StatCard emoji={p.icons.expenses} gradient="rose" label={`${PERIOD_PREFIX[period]} খরচ`} value={currencyCompact(stats.periodExpense)} tone={stats.periodExpense > 0 ? "warn" : "ok"} delay={460} />
                    ) : (
                      <StatCard emoji="⏳" gradient="rose" label={`${PERIOD_PREFIX[period]} ${v("বাকি")}`} value={currencyCompact(stats.periodDue)} tone={stats.periodDue > 0 ? "warn" : "ok"} delay={460} />
                    )}
                    <StatCard emoji="🧾" gradient="brand" label={`${PERIOD_PREFIX[period]} এন্ট্রি`} value={bnNumber(stats.periodCount)} delay={520} />
                  </>
                )}
              </>
            )
          ) : (
            Array.from({ length: 4 }).map((_, i) => <StatCardSkeleton key={i} />)
          )}
        </div>
      </div>

      <div className="mt-6 grid gap-4 pt-[20px] lg:grid-cols-3">
        <Card
          style={{ animationDelay: "440ms" }}
          className="home-card-appear lg:col-span-2 rounded-2xl border border-brand-200 bg-gradient-to-br from-brand-100 to-brand-50 transition-transform duration-200 hover:-translate-y-0.5 dark:border-brand-500/[0.125] dark:from-brand-500/15 dark:to-brand-500/5"
        >
          <CardHeader>
            <CardTitle>
              {samity
                ? period === "all"
                  ? "সকল সময়ের মাসিক জমা"
                  : period === "year"
                    ? "এই বছরের মাসিক জমা"
                    : `${PERIOD_PREFIX[period]} দৈনিক জমা`
                : v(period === "all" ? "সকল সময়ের মাসিক বিক্রি" : period === "year" ? "এই বছরের মাসিক বিক্রি" : `${PERIOD_PREFIX[period]} দৈনিক বিক্রি`)}
            </CardTitle>
          </CardHeader>
          <CardContent className="h-[280px]">
            {hydrated ? (
              <Suspense fallback={<Skeleton className="h-full w-full" />}>
                <SalesChart data={chartData} />
              </Suspense>
            ) : (
              <Skeleton className="h-full w-full" />
            )}
          </CardContent>
        </Card>

        <Card className="rounded-2xl border-0 bg-transparent pt-[20px]">
          <CardHeader className="px-0 pb-2 pt-0">
            <CardTitle className="text-base font-bold">
              {samity ? "শীর্ষ অবদানকারী সদস্য" : salon ? "জনপ্রিয় সেবা" : education ? "শীর্ষ ফি খাত" : v("সবচেয়ে বেশি বিক্রি")}
            </CardTitle>
          </CardHeader>
          <CardContent className="px-0 pb-0">
            {!hydrated ? (
              <ul className="space-y-2">
                {Array.from({ length: 5 }).map((_, i) => (
                  <li key={i} className="flex items-center gap-3">
                    <Skeleton className="h-11 w-11 shrink-0 rounded-[100px]" />
                    <div className="min-w-0 flex-1 space-y-1.5">
                      <Skeleton className="h-4 w-3/4" />
                      <Skeleton className="h-3 w-1/2" />
                    </div>
                    <Skeleton className="h-5 w-14 rounded-full" />
                  </li>
                ))}
              </ul>
            ) : samity ? (
              stats.topMembers.length === 0 ? (
                <p className={typography("body-muted")}>এই সময়ে কোনো চাঁদা জমা হয়নি।</p>
              ) : (
                <ul className="space-y-2">
                  {stats.topMembers.map((m, idx) => (
                    <li
                      key={m.id}
                      style={{ animationDelay: `${480 + idx * 55}ms` }}
                      className="home-card-appear group flex items-center gap-3 rounded-2xl border border-brand-200 bg-gradient-to-br from-brand-100 to-brand-50 px-4 py-[18px] transition-all duration-200 hover:-translate-y-0.5 active:scale-[0.98] dark:border-brand-500/[0.125] dark:from-brand-500/15 dark:to-brand-500/5"
                    >
                      <div className={typography("body", "flex h-11 w-11 shrink-0 items-center justify-center rounded-[100px] bg-white/60 font-semibold text-brand-600 transition-transform duration-200 group-hover:scale-110 group-active:scale-95 dark:bg-white/10 dark:text-brand-300")}>
                        {idx + 1}
                      </div>
                      <div className="min-w-0 flex-1">
                        <p className={typography("body-strong", "truncate")}>{m.name}</p>
                        <p className={typography("body-muted")}>{currency(m.total)} জমা</p>
                      </div>
                      <Badge variant="secondary" className="bg-white text-brand-700 dark:bg-white/10 dark:text-brand-300">{bnNumber(m.count)} বার</Badge>
                    </li>
                  ))}
                </ul>
              )
            ) : stats.bestSelling.length === 0 ? (
              <p className={typography("body-muted")}>{v("এই সময়ে কোনো বিক্রি হয়নি।")}</p>
            ) : (
              <ul className="space-y-2">
                {stats.bestSelling.map((p, idx) => (
                  <li
                    key={p.id}
                    style={{ animationDelay: `${480 + idx * 55}ms` }}
                    className="home-card-appear group flex items-center gap-3 rounded-2xl border border-brand-200 bg-gradient-to-br from-brand-100 to-brand-50 px-4 py-[18px] transition-all duration-200 hover:-translate-y-0.5 active:scale-[0.98] dark:border-brand-500/[0.125] dark:from-brand-500/15 dark:to-brand-500/5"
                  >
                    <div className={typography("body", "flex h-11 w-11 shrink-0 items-center justify-center rounded-[100px] bg-white/60 font-semibold text-brand-600 transition-transform duration-200 group-hover:scale-110 group-active:scale-95 dark:bg-white/10 dark:text-brand-300")}>
                      {idx + 1}
                    </div>
                    <div className="min-w-0 flex-1">
                      <p className={typography("body-strong", "truncate")}>{p.name}</p>
                      <p className={typography("body-muted")}>{currency(p.revenue)} {v("বিক্রি")}</p>
                    </div>
                    <Badge variant="secondary" className="bg-white text-brand-700 dark:bg-white/10 dark:text-brand-300">{bnNumber(p.qty)} {v("বিক্রি")}</Badge>
                  </li>
                ))}
              </ul>
            )}
          </CardContent>
        </Card>
      </div>

      {p.tracksStock && stats.lowStock.length > 0 && (
        <Card className="mt-6 rounded-2xl border-0 bg-transparent">
          <CardHeader className="px-0 pt-0">
            <CardTitle className="text-base font-bold">
              {v("কম স্টকের পণ্য")}
            </CardTitle>
          </CardHeader>
          <CardContent className="px-0 pb-0">
            <ul className="space-y-2">
              {stats.lowStock.map((m, idx) => (
                <li key={m.id}>
                  <Link
                    to={`/stocks?focus=${encodeURIComponent(m.id)}&edit=1`}
                    style={{ animationDelay: `${540 + idx * 55}ms` }}
                    className="home-card-appear group flex w-full items-center gap-3 rounded-2xl border border-rose-200 bg-gradient-to-br from-rose-100 to-rose-50 px-4 py-[18px] text-left transition-all duration-200 hover:-translate-y-0.5 active:scale-[0.98] sm:px-5 sm:py-[22px] dark:border-rose-500/[0.125] dark:from-rose-500/15 dark:to-rose-500/5"
                    aria-label={`${m.name} এর স্টক দেখুন`}
                  >
                    <span aria-hidden="true" className="flex h-11 w-11 shrink-0 items-center justify-center rounded-[100px] bg-white/60 text-xl leading-none select-none transition-transform duration-200 group-hover:scale-110 group-active:scale-95 dark:bg-white/10">
                      ⚠️
                    </span>
                    <span className="min-w-0 flex-1">
                      <span className={typography("body-strong", "block truncate")}>{m.name}</span>
                      <span className={typography("body-muted", "block truncate")}>{m.sku || "—"}</span>
                    </span>
                    <Badge variant="destructive" className="shrink-0 bg-white text-rose-700 hover:bg-white dark:bg-white/10 dark:text-rose-300">
                      {bnNumber(m.stock)} {unitLabel(m.unit)} বাকি
                    </Badge>
                  </Link>
                </li>
              ))}
            </ul>
          </CardContent>
        </Card>
      )}
    </AppLayout>
  );
};

/**
 * Credit-card style net-balance card (Bank Asia + Hisab-Kitab inspiration):
 * rich blue gradient, glossy premium 3D finish (embossed
 * digits), tap to reveal the amount, and a bottom Income / Expense split.
 */
function BalanceCardSkeleton() {
  return (
    <Skeleton aria-busy="true" aria-label="Loading" className="aspect-[16/10] sm:aspect-[1.586/1] w-full max-w-[440px] rounded-[24px]" />
  );
}

const QUICK_TINTS = {
  brand: { bg: "border border-brand-200 bg-gradient-to-br from-brand-100 to-brand-50 dark:border-brand-500/[0.125] dark:from-brand-500/15 dark:to-brand-500/5" },
  rose: { bg: "border border-rose-200 bg-gradient-to-br from-rose-100 to-rose-50 dark:border-rose-500/[0.125] dark:from-rose-500/15 dark:to-rose-500/5" },
} as const;

function QuickAction({
  icon,
  label,
  to,
  tint,
  delay = 0,
}: {
  icon: ReactNode;
  label: string;
  to: string;
  tint: keyof typeof QUICK_TINTS;
  delay?: number;
}) {
  const t = QUICK_TINTS[tint];
  return (
    <Link
      to={to}
      style={{ animationDelay: `${delay}ms` }}
      className={`home-card-appear group flex flex-col items-center justify-center gap-1.5 sm:gap-2 rounded-2xl px-2.5 py-3.5 sm:px-4 sm:py-5 text-center transition-all duration-200 hover:-translate-y-1 active:scale-[0.95] ${t.bg}`}
    >
      <span
        aria-hidden="true"
        className="flex h-10 w-10 sm:h-12 sm:w-12 items-center justify-center rounded-[100px] bg-white/60 text-lg sm:text-2xl leading-none select-none transition-transform duration-200 group-hover:scale-110 group-active:scale-95 dark:bg-white/10"
      >
        {icon}
      </span>
      <span className="text-xs sm:text-[13px] font-semibold sm:font-medium text-foreground leading-tight">{label}</span>
    </Link>
  );
}

function StatCardSkeleton() {
  return (
    <Card className="rounded-2xl border border-brand-200 bg-gradient-to-br from-brand-100 to-brand-50 dark:border-brand-500/[0.125] dark:from-brand-500/15 dark:to-brand-500/5" aria-busy="true" aria-label="Loading">
      <CardContent className="p-3 sm:p-4 md:p-5">
        <div className="flex flex-col justify-between gap-2.5 sm:gap-3">
          <div className="flex items-center justify-between gap-1.5">
            <Skeleton className="h-3.5 w-16" />
            <Skeleton className="h-9 w-9 sm:h-11 sm:w-11 shrink-0 rounded-[100px]" />
          </div>
          <div className="space-y-1">
            <Skeleton className="h-5 sm:h-6 w-20 sm:w-24" />
          </div>
        </div>
      </CardContent>
    </Card>
  );
}

function StatCard({
  emoji,
  gradient,
  label,
  value,
  sub,
  tone,
  delay = 0,
}: {
  emoji: string;
  gradient: "brand" | "rose";
  label: string;
  value: string;
  sub?: string;
  tone?: "ok" | "warn";
  delay?: number;
}) {
  // Permanent Branding Rule:
  // Revenue / Healthy = brand-blue tint, Expense / Due / Low Stock = rose tint.
  const STYLE = {
    brand: { card: "border border-brand-200 bg-gradient-to-br from-brand-100 to-brand-50 dark:border-brand-500/[0.125] dark:from-brand-500/15 dark:to-brand-500/5" },
    rose: { card: "border border-rose-200 bg-gradient-to-br from-rose-100 to-rose-50 dark:border-rose-500/[0.125] dark:from-rose-500/15 dark:to-rose-500/5" },
  } as const;
  const s = STYLE[gradient];

  return (
    <Card
      style={{ animationDelay: `${delay}ms` }}
      className={`home-card-appear group rounded-2xl transition-all duration-200 hover:-translate-y-0.5 active:scale-[0.98] ${s.card}`}
    >
      <CardContent className="p-3 sm:p-4 md:p-5">
        <div className="flex flex-col justify-between gap-2.5 sm:gap-3">
          <div className="flex items-center justify-between gap-1.5">
            <p className={typography("stat-label", "truncate text-xs sm:text-[13px] font-medium text-foreground/75")}>{label}</p>
            <div className="flex h-9 w-9 sm:h-11 sm:w-11 shrink-0 items-center justify-center rounded-[100px] bg-white/60 text-lg sm:text-2xl leading-none select-none transition-transform duration-200 group-hover:scale-110 group-active:scale-95 dark:bg-white/10">
              <span aria-hidden="true">{emoji}</span>
            </div>
          </div>
          <div className="min-w-0">
            <p aria-hidden="true" className={typography("h4", "truncate text-base sm:text-xl font-bold")}>{value}</p>
            {sub && <p className={typography("stat-sub", "mt-0.5 truncate text-[11px]")}>{sub}</p>}
          </div>
        </div>
        {tone === "warn" && (
          <span className="sr-only">
            warning
          </span>
        )}
      </CardContent>
    </Card>
  );
}

export default Index;
