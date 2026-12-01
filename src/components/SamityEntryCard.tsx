import { useMemo, useState } from "react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { useShop } from "@/store/shop";
import { currency, formatDate } from "@/lib/format";
import { toast } from "@/hooks/use-toast";
import { useCustomerNames } from "@/hooks/use-customer-names";
import { typography } from "@/lib/typography";
import { cn } from "@/lib/utils";

/**
 * Member contribution (চাঁদা জমা) & fund withdrawal / expense (উত্তোলন / ব্যয়)
 * form for "সঞ্চয় ও সমিতি" (group funding / savings) accounts.
 *
 * Stored in the same sales / purchases collections so cloud sync, member totals,
 * balance card, and Accounting ("তহবিল") all stay in sync automatically.
 */
export type SamityEntryMode = "deposit" | "withdraw";

const DEPOSIT_CHIPS = ["মাসিক চাঁদা", "সাপ্তাহিক সঞ্চয়", "বিশেষ ফান্ড", "ভর্তি ফি"] as const;
const WITHDRAW_CHIPS = ["সঞ্চয় উত্তোলন", "ঋণ বিতরণ", "মুনাফা বণ্টন", "সমিতি খরচ"] as const;

const TONE = {
  deposit: {
    card: "border-emerald-200 dark:border-emerald-500/[0.125] bg-gradient-to-br from-emerald-100 to-emerald-50 dark:from-emerald-500/15 dark:to-emerald-500/5",
    pillBg: "bg-emerald-50 border-emerald-100 dark:bg-emerald-950/40 dark:border-emerald-500/20",
    pillText: "text-emerald-700 dark:text-emerald-300",
    pillDot: "bg-emerald-500",
    pillLabel: "চাঁদা জমা",
    chipActive: "border-emerald-600 bg-emerald-600 text-white",
    chipIdle: "border-emerald-200 bg-white/80 text-emerald-900 hover:bg-white dark:border-emerald-500/30 dark:bg-white/10 dark:text-emerald-100",
    focus: "focus-visible:ring-emerald-500/20 focus-visible:border-emerald-500",
    cta: "from-emerald-500 to-green-600 hover:from-emerald-600 hover:to-green-700",
    ctaLabel: "চাঁদা জমা সংরক্ষণ",
    memberLabel: "সদস্যের নাম",
    memberPlaceholder: "সদস্যের নাম লিখুন",
    fundLabel: "সঞ্চয়ের ধরন / খাত",
    fundPlaceholder: "যেমন: মাসিক চাঁদা",
  },
  withdraw: {
    card: "border-rose-200 dark:border-rose-500/[0.125] bg-gradient-to-br from-rose-100 to-rose-50 dark:from-rose-500/15 dark:to-rose-500/5",
    pillBg: "bg-rose-50 border-rose-100 dark:bg-rose-950/40 dark:border-rose-500/20",
    pillText: "text-rose-600 dark:text-rose-300",
    pillDot: "bg-rose-500",
    pillLabel: "উত্তোলন / ব্যয়",
    chipActive: "border-rose-600 bg-rose-600 text-white",
    chipIdle: "border-rose-200 bg-white/80 text-rose-900 hover:bg-white dark:border-rose-500/30 dark:bg-white/10 dark:text-rose-100",
    focus: "focus-visible:ring-rose-500/20 focus-visible:border-rose-500",
    cta: "from-rose-500 to-red-600 hover:from-rose-600 hover:to-red-700",
    ctaLabel: "উত্তোলন সংরক্ষণ",
    memberLabel: "সদস্য / প্রাপকের নাম",
    memberPlaceholder: "সদস্য বা প্রাপকের নাম লিখুন",
    fundLabel: "উত্তোলন / ব্যয়ের কারণ",
    fundPlaceholder: "যেমন: সঞ্চয় উত্তোলন বা ঋণ বিতরণ",
  },
} as const;

export default function SamityEntryCard({ mode, preview = false }: { mode: SamityEntryMode; preview?: boolean }) {
  const recordSale = useShop((s) => s.recordSale);
  const recordPurchase = useShop((s) => s.recordPurchase);
  const products = useShop((s) => s.products);
  const purchases = useShop((s) => s.purchases);
  const knownMembers = useCustomerNames();

  const isWithdraw = mode === "withdraw";
  const chips = isWithdraw ? WITHDRAW_CHIPS : DEPOSIT_CHIPS;
  const tone = TONE[mode];

  const [member, setMember] = useState("");
  const [fundType, setFundType] = useState<string>(chips[0]);
  const [amount, setAmount] = useState("");

  const memberSuggestions = useMemo(
    () => Array.from(new Set([...knownMembers, ...purchases.map((p) => p.supplier.trim()).filter(Boolean)])),
    [knownMembers, purchases],
  );
  const fundSuggestions = useMemo(
    () => Array.from(new Set([...chips, ...products.map((p) => p.name.trim()).filter(Boolean)])),
    [chips, products],
  );

  const value = Number(amount);
  const valid = member.trim().length > 0 && fundType.trim().length > 0 && Number.isFinite(value) && value > 0;

  const save = () => {
    if (preview) return;
    if (!member.trim()) return void toast({ title: "সদস্যের নাম লিখুন", variant: "destructive" });
    if (!fundType.trim()) return void toast({ title: "খাত বা কারণ লিখুন", variant: "destructive" });
    if (!(value > 0)) return void toast({ title: "টাকার পরিমাণ লিখুন", variant: "destructive" });

    const known = products.find((p) => p.name.trim().toLowerCase() === fundType.trim().toLowerCase());
    const productId = known?.id ?? `entry:${fundType.trim()}`;
    const saved = isWithdraw
      ? recordPurchase({
          supplier: member.trim(),
          items: [{ productId, name: fundType.trim(), qty: 1, unitCost: value }],
        })
      : recordSale({
          customer: member.trim(),
          items: [{ productId, name: fundType.trim(), qty: 1, unitPrice: value, unitCost: 0 }],
          saleType: "cash",
        });

    if (!saved) {
      toast({ title: "সংরক্ষণ করা যায়নি", variant: "destructive" });
      return;
    }

    setMember("");
    setAmount("");
    toast({
      title: isWithdraw ? "উত্তোলন / ব্যয় সংরক্ষিত হয়েছে" : "চাঁদা জমা সংরক্ষিত হয়েছে",
      description: `${member.trim()} · ${fundType.trim()} · ${currency(value)}`,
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
        <div>
          <label htmlFor={`samity-member-${mode}`} className="mb-1.5 ml-1 block text-xs font-semibold text-muted-foreground">
            {tone.memberLabel}
          </label>
          <Input
            id={`samity-member-${mode}`}
            value={member}
            onChange={(e) => setMember(e.target.value)}
            list={`samity-members-${mode}`}
            placeholder={tone.memberPlaceholder}
            autoComplete="off"
            className={`h-[46px] rounded-xl bg-white dark:bg-white/10 ${tone.focus}`}
          />
          <datalist id={`samity-members-${mode}`}>
            {memberSuggestions.map((n) => (
              <option key={n} value={n} />
            ))}
          </datalist>
        </div>

        <div className="space-y-2">
          <label htmlFor={`samity-fund-${mode}`} className="ml-1 block text-xs font-semibold text-muted-foreground">
            {tone.fundLabel}
          </label>
          <div className="flex flex-wrap gap-1.5">
            {chips.map((c) => (
              <button
                key={c}
                type="button"
                onClick={() => setFundType(c)}
                className={cn(
                  "rounded-full border px-3 py-1 text-xs font-semibold transition-all active:scale-95",
                  fundType === c ? tone.chipActive : tone.chipIdle,
                )}
              >
                {c}
              </button>
            ))}
          </div>
          <Input
            id={`samity-fund-${mode}`}
            value={fundType}
            onChange={(e) => setFundType(e.target.value)}
            list={`samity-funds-${mode}`}
            placeholder={tone.fundPlaceholder}
            autoComplete="off"
            className={`h-[46px] rounded-xl bg-white dark:bg-white/10 ${tone.focus}`}
          />
          <datalist id={`samity-funds-${mode}`}>
            {fundSuggestions.map((n) => (
              <option key={n} value={n} />
            ))}
          </datalist>
        </div>

        <div>
          <label htmlFor={`samity-amount-${mode}`} className="mb-1.5 ml-1 block text-xs font-semibold text-muted-foreground">
            টাকার পরিমাণ (৳)
          </label>
          <Input
            id={`samity-amount-${mode}`}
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
