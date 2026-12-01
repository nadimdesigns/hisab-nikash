import { useEffect, useMemo, useState } from "react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from "@/components/ui/select";
import { LiveClock } from "@/components/LiveClock";
import { ProductPickerSheet } from "@/components/ProductPickerSheet";
import { QtyStepper } from "@/components/QtyStepper";
import { useShop, type PurchaseItem, type SaleItem } from "@/store/shop";
import { appendPayment } from "@/lib/customerPaymentsLog";
import { applyCustomerPayment, DUES_KEY } from "@/lib/customerPayments";
import { loadProfiles, PROFILES_KEY } from "@/lib/customerProfiles";
import { isReadOnly, notifyReadOnlyBlocked } from "@/lib/demoMode";
import { currency, formatDate } from "@/lib/format";
import { typography } from "@/lib/typography";
import { cn } from "@/lib/utils";
import { toast } from "@/hooks/use-toast";
import { useBusinessProfile } from "@/lib/businessProfile";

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

/** Inline টাকা জমা (Payment receipt) card — shown on /new-sale?mode=payment. */
export function PaymentEntryCard() {
  const { v } = useBusinessProfile();
  const { sales, updateSale } = useShop();
  const [dues, setDues] = useState<DueEntry[]>(() => loadDues());
  const [profileNames, setProfileNames] = useState<string[]>(() => Object.keys(loadProfiles()));
  const [now] = useState<Date>(() => new Date());

  const [payCustomer, setPayCustomer] = useState("");
  const [payAmount, setPayAmount] = useState("");
  const [payNote, setPayNote] = useState("");

  useEffect(() => {
    const onStorage = (e: StorageEvent) => {
      if (e.key === DUES_KEY) setDues(loadDues());
      if (e.key === PROFILES_KEY) setProfileNames(Object.keys(loadProfiles()));
    };
    window.addEventListener("storage", onStorage);
    return () => window.removeEventListener("storage", onStorage);
  }, []);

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

    setPayCustomer("");
    setPayAmount("");
    setPayNote("");
    toast({
      title: "টাকা জমা সংরক্ষিত হয়েছে",
      description: `${currency(amount)} ${customerName} এর হিসাবে জমা হয়েছে।`,
    });
  };

  return (
    <div
      style={{ animationDelay: "60ms" }}
      className="home-hero-appear w-full min-w-0 overflow-hidden rounded-3xl border border-brand-200 dark:border-brand-500/[0.125] bg-gradient-to-br from-brand-100 to-brand-50 dark:from-brand-500/15 dark:to-brand-500/5"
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
        <LiveClock bangla pattern="h:mm:ss a" className="text-xs font-medium tabular-nums" />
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
            <span className="text-xs font-semibold text-muted-foreground">বর্তমান বকেয়া</span>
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
  );
}

/** Inline নতুন ক্রয় / খরচ (Purchase / Expense) card — shown on /new-sale?mode=purchase. */
export function PurchaseEntryCard() {
  const { v } = useBusinessProfile();
  const { products, recordPurchase } = useShop();
  const [now] = useState<Date>(() => new Date());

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

  const handlePick = (id: string) => {
    const m =
      products.find((x) => x.id === id) ??
      useShop.getState().products.find((x) => x.id === id);
    if (!m) return;
    setPickId(id);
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
  };

  return (
    <div
      style={{ animationDelay: "60ms" }}
      className="home-hero-appear w-full min-w-0 overflow-hidden rounded-3xl border border-rose-200 dark:border-rose-500/[0.125] bg-gradient-to-br from-rose-100 to-rose-50 px-4 py-5 dark:from-rose-500/15 dark:to-rose-500/5 sm:px-6"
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
  );
}
