import { useEffect, useMemo, useState } from "react";
import { useSearchParams } from "react-router-dom";
import AppLayout from "@/components/AppLayout";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import * as SelectPrimitive from "@radix-ui/react-select";
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from "@/components/ui/select";
import { Skeleton } from "@/components/ui/skeleton";
import { useShop, useShopHydrated, type PurchaseItem, type SaleItem } from "@/store/shop";
import { appendPayment, loadPayments, PAYMENTS_KEY, type PaymentEntry } from "@/lib/customerPaymentsLog";
import { applyCustomerPayment, DUES_KEY } from "@/lib/customerPayments";
import { loadProfiles, PROFILES_KEY } from "@/lib/customerProfiles";
import { isReadOnly, notifyReadOnlyBlocked } from "@/lib/demoMode";
import { currency, formatDate } from "@/lib/format";
import { format } from "date-fns";
import { typography } from "@/lib/typography";
import { cn } from "@/lib/utils";
import { toast } from "@/hooks/use-toast";
import { ProductPickerSheet } from "@/components/ProductPickerSheet";
import { QtyStepper } from "@/components/QtyStepper";
import { useBusinessProfile } from "@/lib/businessProfile";

type AllTxnType = "Cash Sale" | "Due Sale" | "New Payment" | "Purchase" | "Expense";
type AllTxn = {
  id: string;
  type: AllTxnType;
  date: string;
  reference: string;
  summary: string;
  amount: number;
};

type DueEntry = {
  id: string;
  date: string;
  customer: string;
  items: SaleItem[];
  total: number;
};

const loadDues = (): DueEntry[] => {
  try {
    const raw = localStorage.getItem(DUES_KEY);
    return raw ? (JSON.parse(raw) as DueEntry[]) : [];
  } catch {
    return [];
  }
};

/** Bangla labels for transaction types (English values kept for filtering). */
const TXN_TYPE_LABEL: Record<AllTxnType, string> = {
  "Cash Sale": "নগদ বিক্রি",
  "Due Sale": "বাকি বিক্রি",
  "New Payment": "নগদ পেমেন্ট",
  "Purchase": "ক্রয়",
  "Expense": "খরচ",
};

/** খরচ filter shows the same rows as ক্রয় (purchases are the expense records). */
const EXPENSE_ALIASES: AllTxnType[] = ["Purchase", "Expense"];

type AccountingTab = "list" | "payment" | "purchase";

export default function Accounting() {
  const { p: profile, v } = useBusinessProfile();
  const { sales, purchases, products, recordPurchase, updateSale } = useShop();
  const hydrated = useShopHydrated();

  const [searchParams, setSearchParams] = useSearchParams();
  // Personal / family accounts only have the single "সব হিসাব" list (no জমা / খরচ tabs).
  const listOnly = profile.key === "personal";
  const resolveTab = (params: URLSearchParams): AccountingTab => {
    if (listOnly) return "list";
    const t = params.get("tab");
    if (t === "payment") return "payment";
    if (t === "purchase" || params.get("new") === "1") return "purchase";
    return "list";
  };

  const [tab, setTabState] = useState<AccountingTab>(() => resolveTab(searchParams));

  useEffect(() => {
    setTabState(resolveTab(searchParams));
  }, [searchParams]);

  const setTab = (nextTab: AccountingTab) => {
    setTabState(nextTab);
    const next = new URLSearchParams(searchParams);
    if (nextTab === "list") {
      next.delete("tab");
    } else {
      next.set("tab", nextTab);
    }
    next.delete("new");
    setSearchParams(next, { replace: true });
  };

  const [allTypeFilter, setAllTypeFilter] = useState<"all" | AllTxnType>("all");
  const [payments, setPayments] = useState<PaymentEntry[]>(() => loadPayments());
  const [dues, setDues] = useState<DueEntry[]>(() => loadDues());
  const [profileNames, setProfileNames] = useState<string[]>(() => Object.keys(loadProfiles()));
  const [now, setNow] = useState<Date>(() => new Date());

  useEffect(() => {
    const id = setInterval(() => setNow(new Date()), 1000);
    return () => clearInterval(id);
  }, []);

  useEffect(() => {
    const onStorage = (e: StorageEvent) => {
      if (e.key === PAYMENTS_KEY) setPayments(loadPayments());
      if (e.key === DUES_KEY) setDues(loadDues());
      if (e.key === PROFILES_KEY) setProfileNames(Object.keys(loadProfiles()));
    };
    window.addEventListener("storage", onStorage);
    return () => window.removeEventListener("storage", onStorage);
  }, []);

  // ===== Payment (টাকা জমা) form state =====
  const [payCustomer, setPayCustomer] = useState("");
  const [payAmount, setPayAmount] = useState("");
  const [payNote, setPayNote] = useState("");

  const customerDueMap = useMemo(() => {
    const map = new Map<string, number>();
    profileNames.forEach((n) => {
      const k = n.trim();
      if (k) map.set(k, 0);
    });
    sales.forEach((s) => {
      const k = (s.customer || "").trim();
      if (!k || k.toLowerCase() === "unknown") return;
      const paid = s.amountPaid ?? ((s.saleType ?? "cash") === "credit" ? 0 : s.total);
      const out = Math.max(0, s.total - Math.max(0, Math.min(paid, s.total)));
      map.set(k, (map.get(k) ?? 0) + out);
    });
    dues.forEach((d) => {
      const k = (d.customer || "").trim();
      if (!k) return;
      map.set(k, (map.get(k) ?? 0) + d.total);
    });
    return map;
  }, [sales, dues, profileNames]);

  const customerDueOptions = useMemo(() => {
    return Array.from(customerDueMap.entries())
      .map(([name, due]) => ({ name, due: Math.round(due * 100) / 100 }))
      .sort((a, b) => b.due - a.due || a.name.localeCompare(b.name, "bn"));
  }, [customerDueMap]);

  const hasCustomer = Boolean(payCustomer && payCustomer.trim() && payCustomer !== "none");
  const selectedCustomerDue = hasCustomer ? (customerDueMap.get(payCustomer) ?? 0) : 0;

  const submitPayment = () => {
    if (isReadOnly()) {
      notifyReadOnlyBlocked();
      return;
    }
    const amount = parseFloat(payAmount);
    if (!Number.isFinite(amount) || amount <= 0) {
      return toast({ title: "সঠিক টাকার পরিমাণ দিন", variant: "destructive" });
    }

    const customerName = hasCustomer ? payCustomer.trim() : "অন্যান্য";

    if (hasCustomer) {
      if (selectedCustomerDue <= 0) {
        return toast({ title: v("এই কাস্টমারের কোনো বকেয়া নেই"), variant: "destructive" });
      }
      if (amount > selectedCustomerDue + 0.005) {
        return toast({
          title: "পরিমাণ বকেয়ার বেশি",
          description: `${customerName} এর বকেয়া ${currency(selectedCustomerDue)}।`,
          variant: "destructive",
        });
      }
      applyCustomerPayment(
        customerName,
        amount,
        {
          sales,
          dues,
          updateSale,
          setDues: (next) => setDues(next),
        },
        payNote,
      );
    } else {
      appendPayment({
        customer: "অন্যান্য",
        amount,
        allocatedToDues: 0,
        note: payNote?.trim() || undefined,
      });
    }

    setPayments(loadPayments());
    setPayCustomer("");
    setPayAmount("");
    setPayNote("");
    toast({
      title: "টাকা জমা সংরক্ষিত হয়েছে",
      description: `${currency(amount)} ${customerName} এর হিসাবে জমা হয়েছে।`,
    });
    setTab("list");
  };

  // ===== Purchase (নতুন ক্রয় / খরচ) form state =====
  const [supplier, setSupplier] = useState("");
  const [supplierCompany, setSupplierCompany] = useState("");
  const [supplierPhone, setSupplierPhone] = useState("");
  const [items, setItems] = useState<PurchaseItem[]>([]);
  const [pickId, setPickId] = useState("");
  const pickedProduct = products.find((m) => m.id === pickId);
  const [qty, setQty] = useState<number>(10);
  const [cost, setCost] = useState<number>(0);

  const purchaseTotal = useMemo(
    () => items.reduce((s, i) => s + i.qty * i.unitCost, 0),
    [items],
  );

  const handlePick = (v: string) => {
    const m = products.find((x) => x.id === v);
    if (!m) return;
    setPickId(v);
    setCost(m.costPrice);
    if (qty < 1) return;
    const existing = items.find((i) => i.productId === m.id);
    if (existing) {
      setItems(items.map((i) => (i.productId === m.id ? { ...i, qty: i.qty + qty } : i)));
    } else {
      setItems([...items, { productId: m.id, name: m.name, qty, unitCost: m.costPrice }]);
    }
    setPickId("");
    setQty(10);
    setCost(0);
  };

  const submitPurchase = () => {
    if (!supplier.trim()) return toast({ title: v("পাইকারের নাম প্রয়োজন"), variant: "destructive" });
    if (items.length === 0) return toast({ title: "অন্তত একটি আইটেম যোগ করুন", variant: "destructive" });
    recordPurchase({
      supplier,
      supplierCompany: supplierCompany.trim() || undefined,
      supplierPhone: supplierPhone.trim() || undefined,
      items,
    });
    setItems([]);
    setSupplier("");
    setSupplierCompany("");
    setSupplierPhone("");
    toast({ title: v("ক্রয় সংরক্ষিত হয়েছে — স্টক হালনাগাদ হয়েছে") });
    setTab("list");
  };

  const allTransactionsList = useMemo<AllTxn[]>(() => {
    const rows: AllTxn[] = [];
    sales.forEach((s) => {
      const isCredit = s.saleType === "credit";
      const itemNames = s.items.map((it) => it.name.trim()).filter(Boolean).join(", ");
      rows.push({
        id: `sale-${s.id}`,
        type: isCredit ? "Due Sale" : "Cash Sale",
        date: s.date,
        reference: listOnly ? itemNames || s.customer || "—" : s.customer || "—",
        summary: `${s.items.length}টি আইটেম`,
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
        reference: listOnly ? itemNames || supplier || "—" : supplier || "—",
        summary: listOnly && supplier && supplier !== itemNames ? supplier : `${p.items.length}টি আইটেম`,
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
  }, [sales, purchases, payments, listOnly]);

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
      if (t.type === "Purchase") {
        purchaseSum += t.amount;
      }
      if (EXPENSE_ALIASES.includes(t.type)) {
        expenseSum += t.amount;
      }
      if (t.type === "Cash Sale") {
        cashSaleSum += t.amount;
      } else if (t.type === "Due Sale") {
        dueSaleSum += t.amount;
      } else if (t.type === "New Payment") {
        paymentSum += t.amount;
      }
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
        {prefix}{currency(sum)}
      </span>
    );
  };

  return (
    <AppLayout title={tab === "payment" ? "টাকা জমা" : tab === "purchase" ? v("ক্রয় / খরচ") : profile.nav.accounting}>
      <div className="space-y-4">
        <div className="home-card-appear flex items-center gap-2">
          {/* Pill Tab Switcher: সব হিসাব | টাকা জমা | ক্রয় / খরচ */}
          <div
            role="tablist"
            aria-label="হিসাব ও লেনদেন ট্যাব"
            className={cn(
              "flex min-w-0 flex-1 items-stretch gap-1 rounded-full p-1 transition-colors",
              tab === "purchase"
                ? "bg-rose-100/70 dark:bg-rose-500/15"
                : "bg-brand-100/60 dark:bg-brand-500/15",
            )}
          >
            <button
              type="button"
              role="tab"
              aria-selected={tab === "list"}
              onClick={() => setTab("list")}
              className={cn(
                "flex shrink-0 items-center justify-center gap-1 rounded-full px-2 py-2 text-xs font-semibold transition-all sm:px-3 sm:py-2.5 sm:text-sm",
                tab === "list"
                  ? "flex-[1.2] bg-brand-900 text-white shadow-sm"
                  : "flex-1 text-foreground/75 hover:text-foreground",
              )}
            >
              <span className="whitespace-nowrap">সব হিসাব</span>
              {tab === "list" && (
                <span className="inline-flex h-5 min-w-5 shrink-0 items-center justify-center rounded-full bg-white/25 px-1 text-[11px] font-bold leading-none tabular-nums">
                  {allTransactionsList.length}
                </span>
              )}
            </button>
            {!listOnly && (
              <>
            <button
              type="button"
              role="tab"
              aria-selected={tab === "payment"}
              onClick={() => setTab("payment")}
              className={cn(
                "flex shrink-0 items-center justify-center gap-1 rounded-full px-2 py-2 text-xs font-semibold transition-all sm:px-3 sm:py-2.5 sm:text-sm",
                tab === "payment"
                  ? "flex-[1.2] bg-brand-900 text-white shadow-sm"
                  : "flex-1 text-foreground/75 hover:text-foreground",
              )}
            >
              <span className="whitespace-nowrap">টাকা জমা</span>
              {tab === "payment" && (
                <span className="inline-flex h-5 min-w-5 shrink-0 items-center justify-center rounded-full bg-white/25 px-1 text-[11px] font-bold leading-none tabular-nums">
                  {payments.length}
                </span>
              )}
            </button>
            <button
              type="button"
              role="tab"
              aria-selected={tab === "purchase"}
              onClick={() => setTab("purchase")}
              className={cn(
                "flex shrink-0 items-center justify-center gap-1 rounded-full px-2 py-2 text-xs font-semibold transition-all sm:px-3 sm:py-2.5 sm:text-sm",
                tab === "purchase"
                  ? "flex-[1.3] bg-rose-600 text-white shadow-sm"
                  : "flex-1 text-foreground/75 hover:text-foreground",
              )}
            >
              <span className="whitespace-nowrap">{v("ক্রয় / খরচ")}</span>
              {tab === "purchase" && (
                <span className="inline-flex h-5 min-w-5 shrink-0 items-center justify-center rounded-full bg-white/25 px-1 text-[11px] font-bold leading-none tabular-nums">
                  {purchases.length}
                </span>
              )}
            </button>
              </>
            )}
          </div>

          <Select
            value={allTypeFilter}
            onValueChange={(v) => {
              setAllTypeFilter(v as "all" | AllTxnType);
              if (tab !== "list") setTab("list");
            }}
          >
            <SelectPrimitive.Trigger asChild>
              <Button
                variant="outline"
                size="icon"
                className="relative h-11 w-11 shrink-0 rounded-full border border-brand-200 bg-gradient-to-br from-brand-100 to-brand-50 hover:from-brand-200/70 hover:to-brand-100/70 dark:border-brand-500/25 dark:from-brand-500/15 dark:to-brand-500/5"
                aria-label="ফিল্টার খুলুন"
              >
                <span aria-hidden="true" className="text-base leading-none select-none">⚙️</span>
                {allTypeFilter !== "all" && (
                  <span className="absolute -right-0.5 -top-0.5 flex h-4 min-w-4 items-center justify-center rounded-full bg-brand-600 px-1 text-[10px] font-bold text-white ring-2 ring-background">
                    ১
                  </span>
                )}
              </Button>
            </SelectPrimitive.Trigger>
            <SelectContent align="end" className="w-[calc(100vw-2rem)] max-w-xs sm:max-w-sm">
              <SelectItem value="all" className="cursor-pointer py-2.5">
                <span className="flex w-full items-center justify-between gap-3">
                  <span>সব ধরনের</span>
                  {getFilterAmountNode("all")}
                </span>
              </SelectItem>
              <SelectItem value="Purchase" className="cursor-pointer py-2.5">
                <span className="flex w-full items-center justify-between gap-3">
                  <span>{v("ক্রয়")}</span>
                  {getFilterAmountNode("Purchase")}
                </span>
              </SelectItem>
              <SelectItem value="Expense" className="cursor-pointer py-2.5">
                <span className="flex w-full items-center justify-between gap-3">
                  <span>খরচ</span>
                  {getFilterAmountNode("Expense")}
                </span>
              </SelectItem>
              <SelectItem value="Cash Sale" className="cursor-pointer py-2.5">
                <span className="flex w-full items-center justify-between gap-3">
                  <span>{v("নগদ বিক্রি")}</span>
                  {getFilterAmountNode("Cash Sale")}
                </span>
              </SelectItem>
              <SelectItem value="Due Sale" className="cursor-pointer py-2.5">
                <span className="flex w-full items-center justify-between gap-3">
                  <span>{v("বাকি বিক্রি")}</span>
                  {getFilterAmountNode("Due Sale")}
                </span>
              </SelectItem>
              <SelectItem value="New Payment" className="cursor-pointer py-2.5">
                <span className="flex w-full items-center justify-between gap-3">
                  <span>নগদ পেমেন্ট</span>
                  {getFilterAmountNode("New Payment")}
                </span>
              </SelectItem>
            </SelectContent>
          </Select>
        </div>

        {tab === "payment" ? (
          /* ===== Inline টাকা জমা Form (Tint Green) ===== */
          <div
            style={{ animationDelay: "60ms" }}
            className="home-hero-appear w-full min-w-0 overflow-hidden rounded-3xl border border-brand-200 dark:border-brand-500/25 bg-gradient-to-br from-brand-100 to-brand-50 dark:from-brand-500/15 dark:to-brand-500/5"
          >
            <div className="flex items-center justify-between gap-3 px-5 pb-2 pt-5 sm:px-6">
              <div>
                <h2 className={typography("h4", "m-0 leading-tight")}>
                  {formatDate(now, "MMMM d, yyyy")}
                </h2>
              </div>
              <div className="flex items-center gap-1.5 rounded-full border border-brand-200 bg-white px-3 py-1.5 dark:border-brand-500/20 dark:bg-white/10">
                <span className="h-2 w-2 animate-pulse rounded-full bg-brand-500" />
                <span className="text-xs font-bold uppercase tracking-tight text-brand-700 dark:text-brand-300">
                  টাকা জমা
                </span>
              </div>
            </div>

            <div className="mb-4 flex items-center gap-2 px-5 text-muted-foreground sm:px-6">
              <span className="text-xs font-medium tabular-nums">
                {formatDate(now, "h:mm:ss a")}
              </span>
            </div>

            <div className="space-y-4 px-5 pb-6 sm:px-6">
              <div>
                <Label className="mb-1.5 ml-1 block text-xs font-semibold text-muted-foreground">
                  {v("কাস্টমার নির্বাচন (ঐচ্ছিক)")}
                </Label>
                <Select value={payCustomer} onValueChange={setPayCustomer}>
                  <SelectTrigger className="h-12 rounded-2xl bg-white dark:bg-white/10">
                    <SelectValue placeholder={v("কাস্টমার বাছাই করুন (ঐচ্ছিক)...")} />
                  </SelectTrigger>
                  <SelectContent>
                    <SelectItem value="none">{v("অন্যান্য (নির্দিষ্ট কাস্টমার ছাড়া)")}</SelectItem>
                    {customerDueOptions.length > 0 &&
                      customerDueOptions.map((c) => (
                        <SelectItem key={c.name} value={c.name}>
                          {c.name} {c.due > 0 ? `(${v("বাকি")} ${currency(c.due)})` : "(পরিশোধিত)"}
                        </SelectItem>
                      ))}
                  </SelectContent>
                </Select>
              </div>

              {hasCustomer && (
                <div className="flex items-center justify-between rounded-2xl bg-white/80 px-4 py-3 dark:bg-white/10">
                  <span className="text-xs font-semibold text-muted-foreground">
                    বর্তমান বকেয়া
                  </span>
                  <span
                    className={cn(
                      "text-sm font-bold tabular-nums",
                      selectedCustomerDue > 0
                        ? "text-rose-600 dark:text-rose-400"
                        : "text-brand-700 dark:text-brand-300",
                    )}
                  >
                    {currency(selectedCustomerDue)}
                  </span>
                </div>
              )}

              <div>
                <Label className="mb-1.5 ml-1 block text-xs font-semibold text-muted-foreground">
                  জমার পরিমাণ (৳)
                </Label>
                <div className="flex gap-2">
                  <Input
                    type="number"
                    inputMode="decimal"
                    min="0"
                    step="0.01"
                    placeholder="টাকার পরিমাণ লিখুন..."
                    value={payAmount}
                    onChange={(e) => setPayAmount(e.target.value)}
                    className="h-12 flex-1 rounded-2xl bg-white dark:bg-white/10"
                  />
                  {selectedCustomerDue > 0 && (
                    <Button
                      type="button"
                      variant="outline"
                      onClick={() => setPayAmount(String(selectedCustomerDue))}
                      className="h-12 shrink-0 rounded-2xl bg-white px-4 font-semibold text-brand-700 hover:bg-white dark:bg-white/10 dark:text-brand-300"
                    >
                      পুরো বকেয়া
                    </Button>
                  )}
                </div>
              </div>

              <div>
                <Label className="mb-1.5 ml-1 block text-xs font-semibold text-muted-foreground">
                  নোট / বিবরণ (ঐচ্ছিক)
                </Label>
                <Input
                  placeholder="যেমন: বিকাশ / নগদ রসিদ..."
                  value={payNote}
                  onChange={(e) => setPayNote(e.target.value)}
                  className="h-12 rounded-2xl bg-white dark:bg-white/10"
                />
              </div>

              <Button
                type="button"
                onClick={submitPayment}
                size="lg"
                className="w-full gap-2 rounded-2xl bg-gradient-to-r from-brand-700 via-brand-600 to-brand-500 font-bold text-white transition-transform hover:from-brand-600 hover:via-brand-500 hover:to-brand-400 active:scale-[0.98]"
              >
                <span aria-hidden="true" className="text-base leading-none select-none">💾</span>
                টাকা জমা সংরক্ষণ করুন
              </Button>
            </div>
          </div>
        ) : tab === "purchase" ? (
          /* ===== Inline নতুন ক্রয় / খরচ Form (Tint Red) ===== */
          <div
            style={{ animationDelay: "60ms" }}
            className="home-hero-appear w-full min-w-0 overflow-hidden rounded-3xl border border-rose-200 dark:border-rose-500/25 bg-gradient-to-br from-rose-100 to-rose-50 px-4 py-5 dark:from-rose-500/15 dark:to-rose-500/5 sm:px-6"
          >
            <div className="space-y-4">
              <div className="flex items-center justify-between gap-3 pb-1">
                <div>
                  <h2 className={typography("h4", "m-0 leading-tight")}>
                    {formatDate(now, "MMMM d, yyyy")}
                  </h2>
                </div>
                <div className="flex items-center gap-1.5 rounded-full border border-rose-200 bg-white px-3 py-1.5 dark:border-rose-500/20 dark:bg-white/10">
                  <span className="h-2 w-2 animate-pulse rounded-full bg-rose-500" />
                  <span className="text-xs font-bold uppercase tracking-tight text-rose-600 dark:text-rose-300">
                    {v("ক্রয় / খরচ")}
                  </span>
                </div>
              </div>

              <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
                <div className="sm:col-span-2">
                  <Label htmlFor="acc-supplier" className="mb-1.5 ml-1 block text-xs font-semibold text-muted-foreground">
                    {v("পাইকার বা খাতের নাম")}
                  </Label>
                  <Input
                    id="acc-supplier"
                    placeholder={v("পাইকারের নাম")}
                    value={supplier}
                    onChange={(e) => setSupplier(e.target.value)}
                    className="h-12 rounded-2xl bg-white dark:bg-white/10"
                  />
                </div>
                <Input
                  placeholder={v("পাইকারের কোম্পানির নাম")}
                  value={supplierCompany}
                  onChange={(e) => setSupplierCompany(e.target.value)}
                  className="h-12 rounded-2xl bg-white dark:bg-white/10"
                />
                <Input
                  type="tel"
                  placeholder={v("পাইকারের ফোন নম্বর")}
                  value={supplierPhone}
                  onChange={(e) => setSupplierPhone(e.target.value)}
                  className="h-12 rounded-2xl bg-white dark:bg-white/10"
                />
              </div>

              <div className="flex w-full items-start gap-2">
                <div className="w-1/2 min-w-0">
                  <ProductPickerSheet
                    products={products}
                    value={pickId}
                    onChange={handlePick}
                    placeholder={v("পণ্য নির্বাচন করুন...")}
                    className="h-12 rounded-2xl bg-white hover:bg-white dark:bg-white/10 dark:hover:bg-white/10"
                  />
                </div>
                <div className="w-1/2">
                  <QtyStepper value={qty} onChange={setQty} unit={pickedProduct?.unit} className="h-12 rounded-2xl bg-white dark:bg-white/10" />
                </div>
              </div>

              <div>
                <Input
                  type="number"
                  min={0}
                  step="0.01"
                  value={cost}
                  onChange={(e) => setCost(+e.target.value)}
                  placeholder="ইউনিট খরচ"
                  className="h-12 rounded-2xl bg-white dark:bg-white/10"
                />
              </div>

              {items.length === 0 ? (
                <div className="rounded-2xl border border-dashed border-border bg-white/70 py-8 text-center text-xs font-medium text-muted-foreground dark:bg-white/5">
                  এখনো কোনো আইটেম যোগ হয়নি।
                </div>
              ) : (
                <ul className="space-y-2">
                  {items.map((i, idx) => (
                    <li
                      key={idx}
                      className="flex items-center justify-between gap-3 rounded-2xl bg-white/80 px-4 py-[18px] dark:bg-white/10"
                    >
                      <div className="min-w-0 flex-1">
                        <p className="truncate text-sm font-semibold text-foreground">{i.name}</p>
                        <p className="text-xs text-muted-foreground">
                          {i.qty} × {currency(i.unitCost)}
                        </p>
                      </div>
                      <span className="shrink-0 text-sm font-bold tabular-nums text-rose-600 dark:text-rose-400">
                        {currency(i.qty * i.unitCost)}
                      </span>
                      <Button
                        size="icon"
                        variant="ghost"
                        className="h-8 w-8 shrink-0 rounded-[100px] bg-white/60 text-rose-600 hover:bg-rose-50 dark:bg-white/10 dark:text-rose-300"
                        onClick={() => setItems(items.filter((_, j) => j !== idx))}
                      >
                        <span aria-hidden="true" className="text-sm leading-none select-none">🗑️</span>
                      </Button>
                    </li>
                  ))}
                </ul>
              )}

              <div className="flex items-center justify-between border-t border-border pt-3">
                <p className={typography("body-muted")}>সর্বমোট খরচ</p>
                <p className={typography("h3", "text-rose-600 dark:text-rose-400")}>{currency(purchaseTotal)}</p>
              </div>

              <Button
                onClick={submitPurchase}
                className="w-full gap-2 rounded-2xl bg-gradient-to-r from-rose-600 to-red-600 font-bold text-white transition-transform hover:from-rose-700 hover:to-red-700 active:scale-[0.98]"
                size="lg"
                disabled={items.length === 0}
              >
                <span aria-hidden="true" className="text-base leading-none select-none">💾</span>
                {v("ক্রয় সংরক্ষণ করুন")}
              </Button>
            </div>
          </div>
        ) : (
          /* ===== সব হিসাব তালিকা ===== */
          <>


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
                  {filteredAllTransactions.map((t, idx) => {
                    const isRevenue = t.type === "Cash Sale" || t.type === "New Payment";
                    const isOutflow = t.type === "Purchase" || t.type === "Expense";
                    const emoji =
                      t.type === "Cash Sale"
                        ? "💵"
                        : t.type === "New Payment"
                          ? "💰"
                          : t.type === "Due Sale"
                            ? "⏳"
                            : "🧾";

                    return (
                      <li
                        key={t.id}
                        style={{ animationDelay: `${Math.min(idx, 12) * 45 + 100}ms` }}
                        className={cn(
                          "home-card-appear group flex items-center gap-3 rounded-2xl border px-4 py-[18px] transition-all duration-200 hover:-translate-y-0.5 active:scale-[0.98] sm:px-5 sm:py-[22px]",
                          isRevenue
                            ? "border-brand-200 bg-gradient-to-br from-brand-100 to-brand-50 dark:border-brand-500/25 dark:from-brand-500/15 dark:to-brand-500/5"
                            : "border-rose-200 bg-gradient-to-br from-rose-100 to-rose-50 dark:border-rose-500/25 dark:from-rose-500/15 dark:to-rose-500/5",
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
                                {t.reference}
                              </span>
                              <span
                                className={cn(
                                  "inline-flex shrink-0 items-center whitespace-nowrap rounded-full px-2 py-0.5 text-[11px] font-semibold text-white",
                                  isRevenue
                                    ? "bg-brand-600"
                                    : "bg-rose-600",
                                )}
                              >
                                {v(TXN_TYPE_LABEL[t.type])}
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
                              {currency(t.amount)}
                            </span>
                          </div>

                          <div className="mt-1 flex items-center text-xs text-muted-foreground">
                            <span className="truncate">
                              {t.summary} · {format(new Date(t.date), "MMM d, yyyy")}
                            </span>
                          </div>
                        </div>
                      </li>
                    );
                  })}
                </ul>
              )}

              <div className="flex items-center justify-between px-1 pt-2">
                <p className={typography("body-muted")}>
                  {allTransactionsList.length}টি লেনদেনের মধ্যে {filteredAllTransactions.length}টি
                </p>
              </div>
            </div>
          </>
        )}
      </div>
    </AppLayout>
  );
}

