import { useEffect, useMemo, useState } from "react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from "@/components/ui/select";
import { useShop } from "@/store/shop";
import { useAuth } from "@/lib/auth";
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

const CUSTOM_FUNDS_PREFIX = "hisab-nikash-samity-custom-funds";

function getCustomFundsKey(accountId: string, mode: SamityEntryMode): string {
  return `${CUSTOM_FUNDS_PREFIX}:${accountId}:${mode}`;
}

function loadCustomFunds(accountId: string, mode: SamityEntryMode): string[] {
  try {
    const raw = localStorage.getItem(getCustomFundsKey(accountId, mode));
    if (!raw) return [];
    const parsed = JSON.parse(raw);
    if (!Array.isArray(parsed)) return [];
    return parsed.filter((x): x is string => typeof x === "string" && x.trim().length > 0);
  } catch {
    return [];
  }
}

function saveCustomFunds(accountId: string, mode: SamityEntryMode, items: string[]): void {
  try {
    localStorage.setItem(getCustomFundsKey(accountId, mode), JSON.stringify(items));
  } catch {
    /* ignore storage quota errors */
  }
}

const TONE = {
  deposit: {
    card: "border-emerald-200 dark:border-emerald-500/[0.125] bg-gradient-to-br from-emerald-100 to-emerald-50 dark:from-emerald-500/15 dark:to-emerald-500/5",
    pillBg: "bg-emerald-50 border-emerald-100 dark:bg-emerald-950/40 dark:border-emerald-500/20",
    pillText: "text-emerald-700 dark:text-emerald-300",
    pillDot: "bg-emerald-500",
    pillLabel: "চাঁদা জমা",
    focus: "focus-visible:ring-emerald-500/20 focus-visible:border-emerald-500",
    cta: "from-emerald-500 to-green-600 hover:from-emerald-600 hover:to-green-700",
    ctaLabel: "চাঁদা জমা সংরক্ষণ",
    memberLabel: "সদস্যের নাম",
    memberPlaceholder: "সদস্য নির্বাচন করুন...",
    fundLabel: "সঞ্চয়ের ধরন / খাত",
  },
  withdraw: {
    card: "border-rose-200 dark:border-rose-500/[0.125] bg-gradient-to-br from-rose-100 to-rose-50 dark:from-rose-500/15 dark:to-rose-500/5",
    pillBg: "bg-rose-50 border-rose-100 dark:bg-rose-950/40 dark:border-rose-500/20",
    pillText: "text-rose-600 dark:text-rose-300",
    pillDot: "bg-rose-500",
    pillLabel: "উত্তোলন / ব্যয়",
    focus: "focus-visible:ring-rose-500/20 focus-visible:border-rose-500",
    cta: "from-rose-500 to-red-600 hover:from-rose-600 hover:to-red-700",
    ctaLabel: "উত্তোলন সংরক্ষণ",
    memberLabel: "সদস্য / প্রাপকের নাম",
    memberPlaceholder: "সদস্য নির্বাচন করুন...",
    fundLabel: "উত্তোলন / ব্যয়ের কারণ",
  },
} as const;

export default function SamityEntryCard({ mode, preview = false }: { mode: SamityEntryMode; preview?: boolean }) {
  const { user } = useAuth();
  const accountId = user?.id ?? "guest";
  const recordSale = useShop((s) => s.recordSale);
  const recordPurchase = useShop((s) => s.recordPurchase);
  const products = useShop((s) => s.products);
  const purchases = useShop((s) => s.purchases);
  const knownMembers = useCustomerNames();

  const isWithdraw = mode === "withdraw";
  const chips = isWithdraw ? WITHDRAW_CHIPS : DEPOSIT_CHIPS;
  const tone = TONE[mode];

  const [customFunds, setCustomFunds] = useState<string[]>(() => loadCustomFunds(accountId, mode));
  const [member, setMember] = useState("");
  const [fundType, setFundType] = useState<string>(() => {
    const saved = loadCustomFunds(accountId, mode);
    return saved[0] ?? chips[0];
  });
  const [isOtherSelected, setIsOtherSelected] = useState(false);
  const [customInput, setCustomInput] = useState("");
  const [amount, setAmount] = useState("");

  useEffect(() => {
    const loaded = loadCustomFunds(accountId, mode);
    setCustomFunds(loaded);
    setFundType(loaded[0] ?? chips[0]);
    setIsOtherSelected(false);
    setCustomInput("");
  }, [accountId, mode, chips]);

  const memberSuggestions = useMemo(
    () => Array.from(new Set([...knownMembers, ...purchases.map((p) => p.supplier.trim()).filter(Boolean)])),
    [knownMembers, purchases],
  );

  // Account-scoped custom items come first, followed by default chips and existing shop items.
  const fundOptions = useMemo(() => {
    const seen = new Set<string>();
    const list: string[] = [];
    for (const raw of [...customFunds, ...chips, ...products.map((p) => p.name)]) {
      const name = raw.trim();
      if (!name) continue;
      const key = name.toLowerCase();
      if (seen.has(key)) continue;
      seen.add(key);
      list.push(name);
    }
    return list;
  }, [customFunds, chips, products]);

  const persistCustomFundFirst = (name: string) => {
    const trimmed = name.trim();
    if (!trimmed) return;
    const next = [trimmed, ...customFunds.filter((x) => x.trim().toLowerCase() !== trimmed.toLowerCase())];
    setCustomFunds(next);
    saveCustomFunds(accountId, mode, next);
  };

  const handleAddCustomFund = () => {
    const trimmed = customInput.trim();
    if (!trimmed) return;
    persistCustomFundFirst(trimmed);
    setFundType(trimmed);
    setIsOtherSelected(false);
    setCustomInput("");
  };

  const activeFundType = isOtherSelected ? customInput.trim() : fundType.trim();
  const value = Number(amount);
  const valid = member.trim().length > 0 && activeFundType.length > 0 && Number.isFinite(value) && value > 0;

  const save = () => {
    if (preview) return;
    if (!member.trim()) return void toast({ title: "সদস্য নির্বাচন করুন", variant: "destructive" });
    if (!activeFundType) return void toast({ title: "খাত বা কারণ নির্বাচন করুন", variant: "destructive" });
    if (!(value > 0)) return void toast({ title: "টাকার পরিমাণ লিখুন", variant: "destructive" });

    if (isOtherSelected) {
      persistCustomFundFirst(activeFundType);
      setFundType(activeFundType);
      setIsOtherSelected(false);
      setCustomInput("");
    }

    const known = products.find((p) => p.name.trim().toLowerCase() === activeFundType.toLowerCase());
    const productId = known?.id ?? `entry:${activeFundType}`;
    const saved = isWithdraw
      ? recordPurchase({
          supplier: member.trim(),
          items: [{ productId, name: activeFundType, qty: 1, unitCost: value }],
        })
      : recordSale({
          customer: member.trim(),
          items: [{ productId, name: activeFundType, qty: 1, unitPrice: value, unitCost: 0 }],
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
      description: `${member.trim()} · ${activeFundType} · ${currency(value)}`,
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
        <div className="grid grid-cols-12 gap-2">
          <div className="col-span-9 min-w-0">
            <label className="mb-1.5 ml-1 block text-xs font-semibold text-muted-foreground">
              {tone.memberLabel}
            </label>
            <Select value={member} onValueChange={setMember}>
              <SelectTrigger className={`h-[46px] rounded-xl bg-white dark:bg-white/10 ${tone.focus}`}>
                <SelectValue placeholder={tone.memberPlaceholder} />
              </SelectTrigger>
              <SelectContent>
                {memberSuggestions.length === 0 ? (
                  <div className={typography("body-muted", "px-3 py-2")}>
                    এখনো কোনো সদস্য নেই। সদস্য পেজ থেকে যোগ করুন।
                  </div>
                ) : (
                  memberSuggestions.map((n) => (
                    <SelectItem key={n} value={n}>
                      {n}
                    </SelectItem>
                  ))
                )}
              </SelectContent>
            </Select>
          </div>

          <div className="col-span-3 min-w-0">
            <label htmlFor={`samity-amount-${mode}`} className="mb-1.5 ml-1 block truncate text-xs font-semibold text-muted-foreground">
              টাকা (৳)
            </label>
            <Input
              id={`samity-amount-${mode}`}
              type="number"
              inputMode="decimal"
              min={0}
              step="any"
              value={amount}
              onChange={(e) => setAmount(e.target.value)}
              placeholder="৳০"
              className={`h-[46px] rounded-xl bg-white px-2.5 text-center tabular-nums dark:bg-white/10 ${tone.focus}`}
            />
          </div>
        </div>

        <div className="space-y-2.5">
          <span className="ml-1 block text-xs font-semibold text-muted-foreground">
            {tone.fundLabel}
          </span>
          <div
            role="radiogroup"
            aria-label={tone.fundLabel}
            className="grid grid-cols-2 gap-x-3 gap-y-2.5"
          >
            {fundOptions.map((opt) => {
              const checked = !isOtherSelected && fundType === opt;
              return (
                <label
                  key={opt}
                  className="flex cursor-pointer items-start gap-1.5 text-xs leading-snug text-foreground select-none"
                >
                  <input
                    type="radio"
                    name={`samity-fund-radio-${mode}`}
                    value={opt}
                    checked={checked}
                    onChange={() => {
                      setIsOtherSelected(false);
                      setFundType(opt);
                    }}
                    className="peer sr-only"
                  />
                  <span
                    aria-hidden="true"
                    className={cn(
                      "mt-0.5 flex h-4 w-4 shrink-0 items-center justify-center rounded-full border-[1.5px] bg-white transition-colors dark:bg-transparent",
                      isWithdraw
                        ? checked
                          ? "border-rose-600 dark:border-rose-400"
                          : "border-rose-500/75 dark:border-rose-400/70"
                        : checked
                          ? "border-emerald-600 dark:border-emerald-400"
                          : "border-emerald-600/75 dark:border-emerald-400/70",
                    )}
                  >
                    {checked && (
                      <span
                        className={cn(
                          "h-2 w-2 rounded-full",
                          isWithdraw ? "bg-rose-600 dark:bg-rose-400" : "bg-emerald-600 dark:bg-emerald-400",
                        )}
                      />
                    )}
                  </span>
                  <span className="min-w-0 break-words font-medium">{opt}</span>
                </label>
              );
            })}

            <div className="col-span-2 flex items-center gap-2 pt-0.5">
              <label className="relative flex cursor-pointer items-center">
                <input
                  type="radio"
                  name={`samity-fund-radio-${mode}`}
                  value="__other__"
                  checked={isOtherSelected}
                  onChange={() => setIsOtherSelected(true)}
                  aria-label="অন্যান্য"
                  className="peer sr-only"
                />
                <span
                  aria-hidden="true"
                  className={cn(
                    "flex h-4 w-4 shrink-0 items-center justify-center rounded-full border-[1.5px] bg-white transition-colors dark:bg-transparent",
                    isWithdraw
                      ? isOtherSelected
                        ? "border-rose-600 dark:border-rose-400"
                        : "border-rose-500/75 dark:border-rose-400/70"
                      : isOtherSelected
                        ? "border-emerald-600 dark:border-emerald-400"
                        : "border-emerald-600/75 dark:border-emerald-400/70",
                  )}
                >
                  {isOtherSelected && (
                    <span
                      className={cn(
                        "h-2 w-2 rounded-full",
                        isWithdraw ? "bg-rose-600 dark:bg-rose-400" : "bg-emerald-600 dark:bg-emerald-400",
                      )}
                    />
                  )}
                </span>
              </label>
              <div
                className={cn(
                  "flex flex-1 items-center gap-1.5 rounded-xl border bg-white px-3 py-1.5 transition-colors dark:bg-white/10",
                  isOtherSelected
                    ? isWithdraw
                      ? "border-rose-500 ring-1 ring-rose-500/20"
                      : "border-emerald-500 ring-1 ring-emerald-500/20"
                    : "border-dashed border-border dark:border-white/20",
                )}
              >
                <input
                  type="text"
                  value={customInput}
                  onFocus={() => setIsOtherSelected(true)}
                  onChange={(e) => {
                    setIsOtherSelected(true);
                    setCustomInput(e.target.value);
                  }}
                  onKeyDown={(e) => {
                    if (e.key === "Enter" && customInput.trim()) {
                      e.preventDefault();
                      handleAddCustomFund();
                    }
                  }}
                  placeholder="অন্যান্য"
                  aria-label="অন্যান্য খাতের নাম"
                  className="w-full min-w-0 bg-transparent text-xs font-medium text-foreground outline-none placeholder:font-normal placeholder:text-muted-foreground/75"
                />
                <button
                  type="button"
                  disabled={!customInput.trim()}
                  onClick={handleAddCustomFund}
                  aria-label="নতুন খাত যোগ করুন"
                  className={cn(
                    "inline-flex h-6 w-6 shrink-0 items-center justify-center rounded-full text-xs font-bold text-white transition-all active:scale-95 disabled:opacity-35",
                    isWithdraw ? "bg-rose-600 hover:bg-rose-700" : "bg-emerald-600 hover:bg-emerald-700",
                  )}
                >
                  +
                </button>
              </div>
            </div>
          </div>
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
