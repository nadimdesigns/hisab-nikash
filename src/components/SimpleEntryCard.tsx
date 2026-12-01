import { useMemo, useState } from "react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { useShop } from "@/store/shop";
import { currency, formatDate } from "@/lib/format";
import { toast } from "@/hooks/use-toast";
import { useCustomerNames } from "@/hooks/use-customer-names";
import { typography } from "@/lib/typography";

/**
 * The entries of a personal / family account: a name for what it is for (খাতের নাম) and an amount
 * (টাকার পরিমাণ), nothing else. "নগদ আয়" is money received (green card, stored as a sale of one item);
 * "খরচ" is money spent (rose card, stored as a purchase of one item) and also has ব্যক্তির নাম, a plain text field
 * (who it was paid to / for; suggestions, no dropdown). Income - expenses = সঞ্চয় (savings page).
 */
export type EntryMode = "cash" | "expense";

const TONE = {
  cash: {
    card: "border-emerald-200 dark:border-emerald-500/[0.125] bg-gradient-to-br from-emerald-100 to-emerald-50 dark:from-emerald-500/15 dark:to-emerald-500/5",
    pillBg: "bg-emerald-50 border-emerald-100 dark:bg-emerald-950/40 dark:border-emerald-500/20",
    pillText: "text-emerald-700 dark:text-emerald-300",
    pillDot: "bg-emerald-500",
    pillLabel: "আয়",
    focus: "focus-visible:ring-emerald-500/20 focus-visible:border-emerald-500",
    cta: "from-emerald-500 to-green-600 hover:from-emerald-600 hover:to-green-700",
    cta_label: "নগদ আয় সংরক্ষণ",
  },
  expense: {
    card: "border-rose-200 dark:border-rose-500/[0.125] bg-gradient-to-br from-rose-100 to-rose-50 dark:from-rose-500/15 dark:to-rose-500/5",
    pillBg: "bg-rose-50 border-rose-100 dark:bg-rose-950/40 dark:border-rose-500/20",
    pillText: "text-rose-600 dark:text-rose-300",
    pillDot: "bg-rose-500",
    pillLabel: "খরচ",
    focus: "focus-visible:ring-rose-500/20 focus-visible:border-rose-500",
    cta: "from-rose-500 to-red-600 hover:from-rose-600 hover:to-red-700",
    cta_label: "খরচ সংরক্ষণ",
  },
} as const;

export default function SimpleEntryCard({ mode, preview = false }: { mode: EntryMode; preview?: boolean }) {
  const recordSale = useShop((s) => s.recordSale);
  const recordPurchase = useShop((s) => s.recordPurchase);
  const products = useShop((s) => s.products);
  const purchases = useShop((s) => s.purchases);
  const knownPeople = useCustomerNames();
  const [person, setPerson] = useState("");
  const [name, setName] = useState("");
  const [amount, setAmount] = useState("");
  const tone = TONE[mode];
  const isExpense = mode === "expense";

  // Names already used for items (the খাত list), offered as suggestions while typing.
  // Names of people already used (a text field with suggestions: any name may be typed).
  const personSuggestions = useMemo(
    () => Array.from(new Set([...knownPeople, ...purchases.map((p) => p.supplier.trim()).filter(Boolean)])),
    [knownPeople, purchases],
  );
  const suggestions = useMemo(() => Array.from(new Set(products.map((p) => p.name.trim()).filter(Boolean))), [products]);

  const value = Number(amount);
  const valid = name.trim().length > 0 && Number.isFinite(value) && value > 0;

  const save = () => {
    if (preview) return;
    if (!name.trim()) return void toast({ title: "খাতের নাম লিখুন", variant: "destructive" });
    if (!(value > 0)) return void toast({ title: "টাকার পরিমাণ লিখুন", variant: "destructive" });
    const known = products.find((p) => p.name.trim().toLowerCase() === name.trim().toLowerCase());
    const productId = known?.id ?? `entry:${name.trim()}`;
    const saved = isExpense
      ? recordPurchase({ supplier: person.trim() || name.trim(), items: [{ productId, name: name.trim(), qty: 1, unitCost: value }] })
      : recordSale({ customer: "অজানা", items: [{ productId, name: name.trim(), qty: 1, unitPrice: value, unitCost: 0 }], saleType: "cash" });
    if (!saved) {
      toast({ title: "সংরক্ষণ করা যায়নি", variant: "destructive" });
      return;
    }
    setName("");
    setAmount("");
    setPerson("");
    toast({ title: isExpense ? "খরচ সংরক্ষিত হয়েছে" : "আয় সংরক্ষিত হয়েছে", description: `${name.trim()} · ${currency(value)}` });
  };

  return (
    <div
      style={{ animationDelay: "60ms" }}
      className={`home-hero-appear w-full min-w-0 overflow-hidden rounded-3xl border ${tone.card}`}
    >
      <div className="flex items-center justify-between gap-3 px-5 pb-5 pt-5 sm:px-6">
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
        {isExpense && (
          <div>
            <label htmlFor="entry-person" className="mb-1.5 ml-1 block text-xs font-semibold text-muted-foreground">
              ব্যক্তির নাম
            </label>
            <Input
              id="entry-person"
              value={person}
              onChange={(e) => setPerson(e.target.value)}
              list="entry-people"
              placeholder="ব্যক্তির নাম লিখুন"
              autoComplete="off"
              className={`h-[46px] rounded-xl bg-white dark:bg-white/10 ${tone.focus}`}
            />
            <datalist id="entry-people">
              {personSuggestions.map((n) => (
                <option key={n} value={n} />
              ))}
            </datalist>
          </div>
        )}

        <div>
          <label htmlFor={`entry-name-${mode}`} className="mb-1.5 ml-1 block text-xs font-semibold text-muted-foreground">
            খাতের নাম
          </label>
          <Input
            id={`entry-name-${mode}`}
            value={name}
            onChange={(e) => setName(e.target.value)}
            list={`entry-names-${mode}`}
            placeholder="খাতের নাম লিখুন"
            autoComplete="off"
            className={`h-[46px] rounded-xl bg-white dark:bg-white/10 ${tone.focus}`}
          />
          <datalist id={`entry-names-${mode}`}>
            {suggestions.map((n) => (
              <option key={n} value={n} />
            ))}
          </datalist>
        </div>

        <div>
          <label htmlFor={`entry-amount-${mode}`} className="mb-1.5 ml-1 block text-xs font-semibold text-muted-foreground">
            টাকার পরিমাণ
          </label>
          <Input
            id={`entry-amount-${mode}`}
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
          {tone.cta_label}
        </Button>
      </form>
    </div>
  );
}
