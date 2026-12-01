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
 * Student fee collection (ফি আদায়) & institutional expense (প্রতিষ্ঠান খরচ)
 * form for "শিক্ষা প্রতিষ্ঠান" (school / coaching / madrasa) accounts.
 */
export type EducationEntryMode = "fee" | "expense";

const EXPENSE_CHIPS = ["শিক্ষক বেতন", "ভবন ভাড়া", "বিদ্যুৎ ও ইন্টারনেট", "খাতা-কলম ও ছাপা"] as const;
const FALLBACK_FEES = [
  { id: "edu-tuition", name: "মাসিক টিউশন ফি", sellPrice: 1500, costPrice: 0 },
  { id: "edu-admit", name: "ভর্তি ফি", sellPrice: 3000, costPrice: 0 },
  { id: "edu-exam", name: "পরীক্ষার ফি", sellPrice: 500, costPrice: 0 },
  { id: "edu-coach", name: "কোচিং ফি", sellPrice: 1200, costPrice: 0 },
] as const;

const TONE = {
  fee: {
    card: "border-emerald-200 dark:border-emerald-500/[0.125] bg-gradient-to-br from-emerald-100 to-emerald-50 dark:from-emerald-500/15 dark:to-emerald-500/5",
    pillBg: "bg-emerald-50 border-emerald-100 dark:bg-emerald-950/40 dark:border-emerald-500/20",
    pillText: "text-emerald-700 dark:text-emerald-300",
    pillDot: "bg-emerald-500",
    pillLabel: "ফি আদায়",
    chipActive: "border-emerald-600 bg-emerald-600 text-white",
    chipIdle: "border-emerald-200 bg-white/85 text-emerald-950 hover:bg-white dark:border-emerald-500/30 dark:bg-white/10 dark:text-emerald-100",
    focus: "focus-visible:ring-emerald-500/20 focus-visible:border-emerald-500",
    cta: "from-emerald-500 to-green-600 hover:from-emerald-600 hover:to-green-700",
    ctaLabel: "ফি আদায় সংরক্ষণ",
  },
  expense: {
    card: "border-rose-200 dark:border-rose-500/[0.125] bg-gradient-to-br from-rose-100 to-rose-50 dark:from-rose-500/15 dark:to-rose-500/5",
    pillBg: "bg-rose-50 border-rose-100 dark:bg-rose-950/40 dark:border-rose-500/20",
    pillText: "text-rose-600 dark:text-rose-300",
    pillDot: "bg-rose-500",
    pillLabel: "প্রতিষ্ঠান খরচ",
    chipActive: "border-rose-600 bg-rose-600 text-white",
    chipIdle: "border-rose-200 bg-white/85 text-rose-950 hover:bg-white dark:border-rose-500/30 dark:bg-white/10 dark:text-rose-100",
    focus: "focus-visible:ring-rose-500/20 focus-visible:border-rose-500",
    cta: "from-rose-500 to-red-600 hover:from-rose-600 hover:to-red-700",
    ctaLabel: "খরচ সংরক্ষণ",
  },
} as const;

export default function EducationEntryCard({ mode, preview = false }: { mode: EducationEntryMode; preview?: boolean }) {
  const recordSale = useShop((s) => s.recordSale);
  const recordPurchase = useShop((s) => s.recordPurchase);
  const products = useShop((s) => s.products);
  const knownStudents = useCustomerNames();

  const isExpense = mode === "expense";
  const tone = TONE[mode];

  const feeCatalog = useMemo(
    () => (products.length > 0 ? products.slice(0, 12) : FALLBACK_FEES),
    [products],
  );

  // Fee state
  const [student, setStudent] = useState("");
  const [pickedIds, setPickedIds] = useState<string[]>([]);
  const [customFee, setCustomFee] = useState("");
  const [amount, setAmount] = useState("");

  // Expense state
  const [expenseName, setExpenseName] = useState<string>(EXPENSE_CHIPS[0]);
  const [expenseNote, setExpenseNote] = useState("");

  const toggleFee = (id: string) => {
    setPickedIds((prev) => {
      const next = prev.includes(id) ? prev.filter((x) => x !== id) : [...prev, id];
      const sum = next.reduce((acc, fid) => {
        const fee = feeCatalog.find((f) => f.id === fid);
        return acc + (fee?.sellPrice ?? 0);
      }, 0);
      setAmount(sum > 0 ? String(sum) : "");
      return next;
    });
  };

  const value = Number(amount);
  const feeValid =
    student.trim().length > 0 &&
    Number.isFinite(value) &&
    value > 0 &&
    (pickedIds.length > 0 || customFee.trim().length > 0);
  const expenseValid = expenseName.trim().length > 0 && Number.isFinite(value) && value > 0;
  const valid = isExpense ? expenseValid : feeValid;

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

    if (!student.trim()) return void toast({ title: "শিক্ষার্থীর নাম লিখুন", variant: "destructive" });

    const selected = pickedIds
      .map((id) => feeCatalog.find((f) => f.id === id))
      .filter((f): f is (typeof feeCatalog)[number] => Boolean(f));

    let items: SaleItem[];
    if (selected.length > 0) {
      const rawSum = selected.reduce((acc, f) => acc + f.sellPrice, 0);
      const diff = value - rawSum;
      items = selected.map((f, idx) => ({
        productId: f.id,
        name: f.name,
        qty: 1,
        unitPrice: idx === selected.length - 1 ? Math.max(0, f.sellPrice + diff) : f.sellPrice,
        unitCost: f.costPrice ?? 0,
      }));
      if (customFee.trim()) {
        items.push({ productId: `entry:${customFee.trim()}`, name: customFee.trim(), qty: 1, unitPrice: 0, unitCost: 0 });
      }
    } else if (customFee.trim()) {
      items = [{ productId: `entry:${customFee.trim()}`, name: customFee.trim(), qty: 1, unitPrice: value, unitCost: 0 }];
    } else {
      return void toast({ title: "কমপক্ষে একটি ফি বাছাই করুন", variant: "destructive" });
    }

    const saved = recordSale({ customer: student.trim(), items, saleType: "cash" });
    if (!saved) return void toast({ title: "সংরক্ষণ করা যায়নি", variant: "destructive" });

    setStudent("");
    setPickedIds([]);
    setCustomFee("");
    setAmount("");
    toast({
      title: "ফি আদায় সংরক্ষিত হয়েছে",
      description: `${student.trim()} · ${currency(value)}`,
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
              <label htmlFor="edu-expense-name" className="ml-1 block text-xs font-semibold text-muted-foreground">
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
                id="edu-expense-name"
                value={expenseName}
                onChange={(e) => setExpenseName(e.target.value)}
                placeholder="যেমন: শিক্ষক বেতন"
                autoComplete="off"
                className={`h-[46px] rounded-xl bg-white dark:bg-white/10 ${tone.focus}`}
              />
            </div>

            <div>
              <label htmlFor="edu-expense-note" className="mb-1.5 ml-1 block text-xs font-semibold text-muted-foreground">
                প্রাপক / বিবরণ (ঐচ্ছিক)
              </label>
              <Input
                id="edu-expense-note"
                value={expenseNote}
                onChange={(e) => setExpenseNote(e.target.value)}
                placeholder="শিক্ষক বা প্রাপকের নাম"
                autoComplete="off"
                className={`h-[46px] rounded-xl bg-white dark:bg-white/10 ${tone.focus}`}
              />
            </div>
          </>
        ) : (
          <>
            <div>
              <label htmlFor="edu-student" className="mb-1.5 ml-1 block text-xs font-semibold text-muted-foreground">
                শিক্ষার্থীর নাম
              </label>
              <Input
                id="edu-student"
                value={student}
                onChange={(e) => setStudent(e.target.value)}
                list="edu-students"
                placeholder="শিক্ষার্থীর নাম লিখুন"
                autoComplete="off"
                className={`h-[46px] rounded-xl bg-white dark:bg-white/10 ${tone.focus}`}
              />
              <datalist id="edu-students">
                {knownStudents.map((n) => (
                  <option key={n} value={n} />
                ))}
              </datalist>
            </div>

            <div className="space-y-2">
              <label className="ml-1 block text-xs font-semibold text-muted-foreground">
                ফি-এর ধরন বাছাই করুন
              </label>
              <div className="flex flex-wrap gap-1.5">
                {feeCatalog.map((fee) => {
                  const on = pickedIds.includes(fee.id);
                  return (
                    <button
                      key={fee.id}
                      type="button"
                      onClick={() => toggleFee(fee.id)}
                      className={cn(
                        "rounded-full border px-3 py-1.5 text-xs font-semibold transition-all active:scale-95",
                        on ? tone.chipActive : tone.chipIdle,
                      )}
                    >
                      {fee.name} · {currency(fee.sellPrice)}
                    </button>
                  );
                })}
              </div>
              <Input
                id="edu-custom-fee"
                value={customFee}
                onChange={(e) => setCustomFee(e.target.value)}
                placeholder="অন্য কোনো ফি থাকলে লিখুন (ঐচ্ছিক)"
                autoComplete="off"
                className={`h-[46px] rounded-xl bg-white dark:bg-white/10 ${tone.focus}`}
              />
            </div>
          </>
        )}

        <div>
          <label htmlFor={`edu-amount-${mode}`} className="mb-1.5 ml-1 block text-xs font-semibold text-muted-foreground">
            {isExpense ? "খরচের পরিমাণ (৳)" : "মোট ফি (৳)"}
          </label>
          <Input
            id={`edu-amount-${mode}`}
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
