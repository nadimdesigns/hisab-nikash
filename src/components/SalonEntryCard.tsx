import { useMemo, useState } from "react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { useShop, type SaleItem } from "@/store/shop";
import { currency, formatDate } from "@/lib/format";
import { toast } from "@/hooks/use-toast";
import { useCustomerNames } from "@/hooks/use-customer-names";
import { typography } from "@/lib/typography";
import { cn } from "@/lib/utils";

/**
 * Fast service-billing (নগদ বিল) & salon-expense (খরচ) form for "সেলুন / পার্লার" accounts.
 *
 * Walk-in billing is 2 taps: pick one or more services from the salon's rate card
 * (total auto-calculates, still editable for discounts) and tap save.
 */
export type SalonEntryMode = "bill" | "expense";

const EXPENSE_CHIPS = ["শ্যাম্পু ও ক্রিম", "স্টাফ বেতন", "দোকান ভাড়া", "বিদ্যুৎ বিল"] as const;
const FALLBACK_SERVICES = [
  { id: "salon-cut", name: "চুল কাটা / হেয়ারকাট", sellPrice: 120, costPrice: 20 },
  { id: "salon-shave", name: "দাড়ি কাটা / শেভিং", sellPrice: 60, costPrice: 15 },
  { id: "salon-facial", name: "ফেসিয়াল / ক্লিনআপ", sellPrice: 500, costPrice: 150 },
  { id: "salon-spa", name: "হেয়ার স্পা", sellPrice: 700, costPrice: 200 },
] as const;

const TONE = {
  bill: {
    card: "border-emerald-200 dark:border-emerald-500/[0.125] bg-gradient-to-br from-emerald-100 to-emerald-50 dark:from-emerald-500/15 dark:to-emerald-500/5",
    pillBg: "bg-emerald-50 border-emerald-100 dark:bg-emerald-950/40 dark:border-emerald-500/20",
    pillText: "text-emerald-700 dark:text-emerald-300",
    pillDot: "bg-emerald-500",
    pillLabel: "নগদ বিল",
    chipActive: "border-emerald-600 bg-emerald-600 text-white",
    chipIdle: "border-emerald-200 bg-white/85 text-emerald-950 hover:bg-white dark:border-emerald-500/30 dark:bg-white/10 dark:text-emerald-100",
    focus: "focus-visible:ring-emerald-500/20 focus-visible:border-emerald-500",
    cta: "from-emerald-500 to-green-600 hover:from-emerald-600 hover:to-green-700",
    ctaLabel: "বিল সংরক্ষণ",
  },
  expense: {
    card: "border-rose-200 dark:border-rose-500/[0.125] bg-gradient-to-br from-rose-100 to-rose-50 dark:from-rose-500/15 dark:to-rose-500/5",
    pillBg: "bg-rose-50 border-rose-100 dark:bg-rose-950/40 dark:border-rose-500/20",
    pillText: "text-rose-600 dark:text-rose-300",
    pillDot: "bg-rose-500",
    pillLabel: "সেলুন খরচ",
    chipActive: "border-rose-600 bg-rose-600 text-white",
    chipIdle: "border-rose-200 bg-white/85 text-rose-950 hover:bg-white dark:border-rose-500/30 dark:bg-white/10 dark:text-rose-100",
    focus: "focus-visible:ring-rose-500/20 focus-visible:border-rose-500",
    cta: "from-rose-500 to-red-600 hover:from-rose-600 hover:to-red-700",
    ctaLabel: "খরচ সংরক্ষণ",
  },
} as const;

export default function SalonEntryCard({ mode, preview = false }: { mode: SalonEntryMode; preview?: boolean }) {
  const recordSale = useShop((s) => s.recordSale);
  const recordPurchase = useShop((s) => s.recordPurchase);
  const products = useShop((s) => s.products);
  const knownCustomers = useCustomerNames();

  const isExpense = mode === "expense";
  const tone = TONE[mode];

  const services = useMemo(
    () => (products.length > 0 ? products.slice(0, 12) : FALLBACK_SERVICES),
    [products],
  );

  // Bill state
  const [customer, setCustomer] = useState("");
  const [pickedIds, setPickedIds] = useState<string[]>([]);
  const [customService, setCustomService] = useState("");
  const [amount, setAmount] = useState("");

  // Expense state
  const [expenseName, setExpenseName] = useState<string>(EXPENSE_CHIPS[0]);
  const [expenseNote, setExpenseNote] = useState("");

  const toggleService = (id: string) => {
    setPickedIds((prev) => {
      const next = prev.includes(id) ? prev.filter((x) => x !== id) : [...prev, id];
      const sum = next.reduce((acc, sid) => {
        const svc = services.find((s) => s.id === sid);
        return acc + (svc?.sellPrice ?? 0);
      }, 0);
      setAmount(sum > 0 ? String(sum) : "");
      return next;
    });
  };

  const value = Number(amount);
  const billValid = Number.isFinite(value) && value > 0 && (pickedIds.length > 0 || customService.trim().length > 0);
  const expenseValid = expenseName.trim().length > 0 && Number.isFinite(value) && value > 0;
  const valid = isExpense ? expenseValid : billValid;

  const save = () => {
    if (preview) return;
    if (!(value > 0)) return void toast({ title: "টাকার পরিমাণ লিখুন", variant: "destructive" });

    if (isExpense) {
      if (!expenseName.trim()) return void toast({ title: "খরচের খাত লিখুন", variant: "destructive" });
      const saved = recordPurchase({
        supplier: expenseNote.trim() || expenseName.trim(),
        items: [{ productId: `entry:${expenseName.trim()}`, name: expenseName.trim(), qty: 1, unitCost: value }],
      });
      if (!saved) return void toast({ title: "সংরক্ষণ করা যায়নি", variant: "destructive" });
      setAmount("");
      setExpenseNote("");
      toast({ title: "খরচ সংরক্ষিত হয়েছে", description: `${expenseName.trim()} · ${currency(value)}` });
      return;
    }

    const selected = pickedIds
      .map((id) => services.find((s) => s.id === id))
      .filter((s): s is (typeof services)[number] => Boolean(s));

    let items: SaleItem[];
    if (selected.length > 0) {
      const rawSum = selected.reduce((acc, s) => acc + s.sellPrice, 0);
      // If user edited the final bill amount (e.g. discount), scale proportionally onto the last item.
      const diff = value - rawSum;
      items = selected.map((s, idx) => ({
        productId: s.id,
        name: s.name,
        qty: 1,
        unitPrice: idx === selected.length - 1 ? Math.max(0, s.sellPrice + diff) : s.sellPrice,
        unitCost: s.costPrice ?? 0,
      }));
      if (customService.trim()) {
        items.push({ productId: `entry:${customService.trim()}`, name: customService.trim(), qty: 1, unitPrice: 0, unitCost: 0 });
      }
    } else if (customService.trim()) {
      items = [{ productId: `entry:${customService.trim()}`, name: customService.trim(), qty: 1, unitPrice: value, unitCost: 0 }];
    } else {
      return void toast({ title: "কমপক্ষে একটি সেবা বাছাই করুন", variant: "destructive" });
    }

    const customerName = customer.trim() || "ওয়াক-ইন কাস্টমার";
    const saved = recordSale({ customer: customerName, items, saleType: "cash" });
    if (!saved) return void toast({ title: "সংরক্ষণ করা যায়নি", variant: "destructive" });

    setCustomer("");
    setPickedIds([]);
    setCustomService("");
    setAmount("");
    toast({
      title: "বিল সংরক্ষিত হয়েছে",
      description: `${customerName} · ${currency(value)}`,
    });
  };

  return (
    <div
      style={{ animationDelay: "60ms" }}
      className={`home-hero-appear w-full min-w-0 overflow-hidden rounded-3xl border ${tone.card}`}
    >
      <div className="flex items-center justify-between gap-3 px-5 pb-4 pt-5 sm:px-6">
        <h2 className={typography("h4", "m-0 leading-tight")}>{formatDate(new Date(), "MMMM d, yyyy")}</h2>
        <div className={`flex items-center gap-1.5 rounded-full border px-3 py-1.5 ${tone.pillBg}`}>
          <span className={`h-2 w-2 rounded-full ${tone.pillDot} animate-pulse`} />
          <span className={`text-xs font-bold tracking-tight ${tone.pillText}`}>{tone.pillLabel}</span>
        </div>
      </div>

      <form
        className="space-y-4 px-5 pb-5 sm:px-6 sm:pb-6"
        onSubmit={(e) => {
          e.preventDefault();
          save();
        }}
      >
        {isExpense ? (
          <>
            <div className="space-y-2">
              <label htmlFor="salon-expense-name" className="ml-1 block text-xs font-semibold text-muted-foreground">
                খরচের খাত
              </label>
              <div className="flex flex-wrap gap-1.5">
                {EXPENSE_CHIPS.map((c) => (
                  <button
                    key={c}
                    type="button"
                    onClick={() => setExpenseName(c)}
                    className={cn(
                      "rounded-full border px-3 py-1 text-xs font-semibold transition-all active:scale-95",
                      expenseName === c ? tone.chipActive : tone.chipIdle,
                    )}
                  >
                    {c}
                  </button>
                ))}
              </div>
              <Input
                id="salon-expense-name"
                value={expenseName}
                onChange={(e) => setExpenseName(e.target.value)}
                placeholder="যেমন: শ্যাম্পু ও ক্রিম"
                autoComplete="off"
                className={`h-[46px] rounded-xl bg-white dark:bg-white/10 ${tone.focus}`}
              />
            </div>

            <div>
              <label htmlFor="salon-expense-note" className="mb-1.5 ml-1 block text-xs font-semibold text-muted-foreground">
                সরবরাহকারী / বিবরণ (ঐচ্ছিক)
              </label>
              <Input
                id="salon-expense-note"
                value={expenseNote}
                onChange={(e) => setExpenseNote(e.target.value)}
                placeholder="দোকান বা স্টাফের নাম"
                autoComplete="off"
                className={`h-[46px] rounded-xl bg-white dark:bg-white/10 ${tone.focus}`}
              />
            </div>
          </>
        ) : (
          <>
            <div className="space-y-2">
              <label className="ml-1 block text-xs font-semibold text-muted-foreground">
                সেবা বাছাই করুন (একাধিক বাছাই করা যাবে)
              </label>
              <div className="flex flex-wrap gap-1.5">
                {services.map((svc) => {
                  const on = pickedIds.includes(svc.id);
                  return (
                    <button
                      key={svc.id}
                      type="button"
                      onClick={() => toggleService(svc.id)}
                      className={cn(
                        "rounded-full border px-3 py-1.5 text-xs font-semibold transition-all active:scale-95",
                        on ? tone.chipActive : tone.chipIdle,
                      )}
                    >
                      {svc.name} · {currency(svc.sellPrice)}
                    </button>
                  );
                })}
              </div>
              <Input
                id="salon-custom-service"
                value={customService}
                onChange={(e) => setCustomService(e.target.value)}
                placeholder="অন্য কোনো সেবা থাকলে লিখুন (ঐচ্ছিক)"
                autoComplete="off"
                className={`h-[46px] rounded-xl bg-white dark:bg-white/10 ${tone.focus}`}
              />
            </div>

            <div>
              <label htmlFor="salon-customer" className="mb-1.5 ml-1 block text-xs font-semibold text-muted-foreground">
                কাস্টমারের নাম (ঐচ্ছিক)
              </label>
              <Input
                id="salon-customer"
                value={customer}
                onChange={(e) => setCustomer(e.target.value)}
                list="salon-customers"
                placeholder="ওয়াক-ইন কাস্টমার"
                autoComplete="off"
                className={`h-[46px] rounded-xl bg-white dark:bg-white/10 ${tone.focus}`}
              />
              <datalist id="salon-customers">
                {knownCustomers.map((n) => (
                  <option key={n} value={n} />
                ))}
              </datalist>
            </div>
          </>
        )}

        <div>
          <label htmlFor={`salon-amount-${mode}`} className="mb-1.5 ml-1 block text-xs font-semibold text-muted-foreground">
            {isExpense ? "খরচের পরিমাণ (৳)" : "মোট বিল (৳)"}
          </label>
          <Input
            id={`salon-amount-${mode}`}
            type="number"
            inputMode="decimal"
            min={0}
            step="any"
            value={amount}
            onChange={(e) => setAmount(e.target.value)}
            placeholder="টাকার পরিমাণ লিখুন"
            className={`h-[46px] rounded-xl bg-white dark:bg-white/10 ${tone.focus}`}
          />
        </div>

        <Button
          type="submit"
          size="lg"
          disabled={!preview && !valid}
          className={`w-full rounded-2xl bg-gradient-to-r ${tone.cta} py-4 font-bold tracking-wide text-white transition-all active:scale-[0.98]`}
        >
          <span aria-hidden="true" className="text-base leading-none select-none">💾</span>
          {tone.ctaLabel}
        </Button>
      </form>
    </div>
  );
}
