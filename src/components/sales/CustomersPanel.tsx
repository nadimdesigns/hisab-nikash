import { useEffect, useMemo, useState } from "react";
import { LiveClock } from "@/components/LiveClock";
import { Link, useSearchParams } from "react-router-dom";
import type { DateRange } from "react-day-picker";
import { z } from "zod";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Calendar } from "@/components/ui/calendar";
import { Card, CardContent } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Textarea } from "@/components/ui/textarea";
import { Popover, PopoverContent, PopoverTrigger } from "@/components/ui/popover";
import { RadioGroup, RadioGroupItem } from "@/components/ui/radio-group";
import {
  Dialog,
  DialogContent,
  DialogHeader,
  DialogTitle,
  DialogTrigger,
} from "@/components/ui/dialog";

import { cn } from "@/lib/utils";
import { currency, formatDate, useResponsiveCurrency } from "@/lib/format";
import { typography } from "@/lib/typography";
import { useShop, type SaleItem } from "@/store/shop";
import { loadProfiles, upsertProfile } from "@/lib/customerProfiles";
import { dataKey, isReadOnly, notifyReadOnlyBlocked } from "@/lib/demoMode";
import { useToast } from "@/hooks/use-toast";
import { useBusinessProfile } from "@/lib/businessProfile";

const customerSchema = z.object({
  name: z
    .string()
    .trim()
    .nonempty({ message: "কাস্টমারের নাম আবশ্যক" })
    .max(100, { message: "নাম ১০০ অক্ষরের কম হতে হবে" }),
  phone: z
    .string()
    .trim()
    .max(20, { message: "ফোন ২০ অক্ষরের কম হতে হবে" })
    .regex(/^[+\d\s()-]*$/, { message: "শুধু সংখ্যা, স্পেস এবং + ( ) - অনুমোদিত" })
    .optional()
    .or(z.literal("")),
  email: z
    .string()
    .trim()
    .max(255, { message: "ইমেইল অনেক বড়" })
    .email({ message: "অবৈধ ইমেইল ঠিকানা" })
    .optional()
    .or(z.literal("")),
  address: z
    .string()
    .trim()
    .max(200, { message: "ঠিকানা ২০০ অক্ষরের কম হতে হবে" })
    .optional()
    .or(z.literal("")),
  notes: z
    .string()
    .trim()
    .max(500, { message: "নোট ৫০০ অক্ষরের কম হতে হবে" })
    .optional()
    .or(z.literal("")),
});

type FormErrors = Partial<Record<"name" | "phone" | "email" | "address" | "notes", string>>;

type DueEntry = {
  id: string;
  date: string;
  customer: string;
  items: SaleItem[];
  total: number;
};

const DUES_KEY = dataKey("medishop-dues-v1");

const loadDues = (): DueEntry[] => {
  try {
    const raw = localStorage.getItem(DUES_KEY);
    return raw ? (JSON.parse(raw) as DueEntry[]) : [];
  } catch {
    return [];
  }
};

type CustomerRow = {
  name: string;
  purchases: number;
  cashBilled: number;
  dueEntries: number;
  dueBilled: number;
  totalBilled: number;
  paid: number;
  due: number;
  lastPurchase: string | null;
};

type CustSortKey =
  | "name-asc"
  | "name-desc"
  | "due-desc"
  | "due-asc"
  | "billed-desc"
  | "billed-asc"
  | "purchases-desc"
  | "recent";

export default function CustomersPanel() {
  const { v } = useBusinessProfile();
  const { sales } = useShop();
  const fmtMoney = useResponsiveCurrency();

  // Self-managed dues — kept in sync across tabs/components via storage events.
  const [dues, setDues] = useState<DueEntry[]>(() => loadDues());
  const [profileNames, setProfileNames] = useState<string[]>(() => Object.keys(loadProfiles()));
  useEffect(() => {
    const handler = (e: StorageEvent) => {
      if (e.key === DUES_KEY) setDues(loadDues());
      if (e.key && e.key.includes("medishop-customer-profiles")) {
        setProfileNames(Object.keys(loadProfiles()));
      }
    };
    window.addEventListener("storage", handler);
    return () => window.removeEventListener("storage", handler);
  }, []);
  // Refresh profile-registered customers whenever this panel remounts / becomes visible.
  useEffect(() => {
    const refresh = () => setProfileNames(Object.keys(loadProfiles()));
    refresh();
    window.addEventListener("focus", refresh);
    return () => window.removeEventListener("focus", refresh);
  }, []);

  // ===== Aggregation =====
  const customers = useMemo<CustomerRow[]>(() => {
    const map = new Map<string, CustomerRow>();
    const blank = (name: string): CustomerRow => ({
      name,
      purchases: 0,
      cashBilled: 0,
      dueEntries: 0,
      dueBilled: 0,
      totalBilled: 0,
      paid: 0,
      due: 0,
      lastPurchase: null,
    });
    sales.forEach((s) => {
      const key = s.customer || "Walk-in";
      const cur = map.get(key) ?? blank(key);
      // Resolve actual amounts paid vs outstanding for this sale.
      // Defaults: cash sales fully paid, credit sales unpaid (matches store).
      const paidForSale =
        s.amountPaid ?? ((s.saleType ?? "cash") === "credit" ? 0 : s.total);
      const clampedPaid = Math.max(0, Math.min(paidForSale, s.total));
      const outstanding = s.total - clampedPaid;
      cur.purchases += 1;
      cur.cashBilled += s.total;
      cur.totalBilled += s.total;
      cur.paid += clampedPaid;
      if (outstanding > 0) {
        cur.due += outstanding;
      }
      if (!cur.lastPurchase || new Date(s.date) > new Date(cur.lastPurchase)) {
        cur.lastPurchase = s.date;
      }
      map.set(key, cur);
    });
    dues.forEach((d) => {
      const key = d.customer || "Walk-in";
      const cur = map.get(key) ?? blank(key);
      cur.dueEntries += 1;
      cur.dueBilled += d.total;
      cur.totalBilled += d.total;
      cur.due += d.total;
      if (!cur.lastPurchase || new Date(d.date) > new Date(cur.lastPurchase)) {
        cur.lastPurchase = d.date;
      }
      map.set(key, cur);
    });
    // Include customers registered via the "Add Customer" flow even if they
    // have no transactions yet — otherwise adding a customer looks like a no-op.
    profileNames.forEach((name) => {
      const key = name.trim();
      if (!key) return;
      if (!map.has(key)) map.set(key, blank(key));
    });
    return Array.from(map.values()).sort((a, b) => b.totalBilled - a.totalBilled);
  }, [sales, dues, profileNames]);

  // ===== Tab & Filters =====
  const { toast } = useToast();
  const [searchParams, setSearchParams] = useSearchParams();
  const resolveTab = (params: URLSearchParams): "list" | "new" =>
    params.get("new") === "1" || params.get("tab") === "new" ? "new" : "list";

  const [tab, setTabState] = useState<"list" | "new">(() => resolveTab(searchParams));

  useEffect(() => {
    setTabState(resolveTab(searchParams));
  }, [searchParams]);

  const setTab = (nextTab: "list" | "new") => {
    setTabState(nextTab);
    const next = new URLSearchParams(searchParams);
    next.delete("new");
    if (nextTab === "list") {
      next.delete("tab");
    } else {
      next.set("tab", "new");
    }
    setSearchParams(next, { replace: true });
  };

  // ===== Inline New Customer Form state =====
  const [name, setName] = useState("");
  const [phone, setPhone] = useState("");
  const [email, setEmail] = useState("");
  const [address, setAddress] = useState("");
  const [notes, setNotes] = useState("");
  const [errors, setErrors] = useState<FormErrors>({});
  const [now] = useState<Date>(() => new Date());

  const handleCreateCustomer = (e: React.FormEvent) => {
    e.preventDefault();
    if (isReadOnly()) {
      notifyReadOnlyBlocked();
      return;
    }
    const result = customerSchema.safeParse({ name, phone, email, address, notes });
    if (!result.success) {
      const fieldErrors: FormErrors = {};
      result.error.issues.forEach((issue) => {
        const key = issue.path[0] as keyof FormErrors;
        if (!fieldErrors[key]) fieldErrors[key] = issue.message;
      });
      setErrors(fieldErrors);
      return;
    }
    const cleanName = result.data.name;
    const existing = loadProfiles();
    if (Object.keys(existing).some((k) => k.toLowerCase() === cleanName.toLowerCase())) {
      setErrors({ name: "এই নামে একজন কাস্টমার আগে থেকেই আছে" });
      return;
    }
    setErrors({});
    upsertProfile(cleanName, {
      phone: result.data.phone || undefined,
      email: result.data.email || undefined,
      address: result.data.address || undefined,
      notes: result.data.notes || undefined,
    });
    setProfileNames(Object.keys(loadProfiles()));
    toast({ title: v("কাস্টমার সংরক্ষিত হয়েছে"), description: `${cleanName} যোগ করা হয়েছে।` });
    setName("");
    setPhone("");
    setEmail("");
    setAddress("");
    setNotes("");
    setTab("list");
  };

  const [custQuery, setCustQuery] = useState("");
  const [custStatus, setCustStatus] = useState<"all" | "due" | "cleared">("all");
  const [custDueRange, setCustDueRange] = useState<"any" | "gt0" | "gt500" | "gt2000">("any");
  const [custSort, setCustSort] = useState<CustSortKey>("billed-desc");
  const [custDateRange, setCustDateRange] = useState<DateRange | undefined>(undefined);

  const customerActivity = useMemo(() => {
    const map = new Map<string, number[]>();
    const push = (name: string, iso: string) => {
      const key = name || "Walk-in";
      const arr = map.get(key) ?? [];
      arr.push(new Date(iso).getTime());
      map.set(key, arr);
    };
    sales.forEach((s) => push(s.customer, s.date));
    dues.forEach((d) => push(d.customer, d.date));
    return map;
  }, [sales, dues]);

  const filteredCustomers = useMemo(() => {
    const q = custQuery.trim().toLowerCase();
    const fromTs = custDateRange?.from ? new Date(custDateRange.from).setHours(0, 0, 0, 0) : null;
    const toSrc = custDateRange?.to ?? custDateRange?.from;
    const toTs = toSrc ? new Date(toSrc).setHours(23, 59, 59, 999) : null;

    const list = customers.filter((c) => {
      if (q && !c.name.toLowerCase().includes(q)) return false;
      if (custStatus === "due" && c.due <= 0) return false;
      if (custStatus === "cleared" && c.due > 0) return false;
      if (custDueRange === "gt0" && c.due <= 0) return false;
      if (custDueRange === "gt500" && c.due <= 500) return false;
      if (custDueRange === "gt2000" && c.due <= 2000) return false;
      if (fromTs !== null && toTs !== null) {
        const times = customerActivity.get(c.name) ?? [];
        const hasActivity = times.some((t) => t >= fromTs && t <= toTs);
        if (!hasActivity) return false;
      }
      return true;
    });

    const byName = (a: CustomerRow, b: CustomerRow) =>
      a.name.localeCompare(b.name, undefined, { sensitivity: "base" });
    const sorted = [...list];
    switch (custSort) {
      case "name-asc":
        sorted.sort(byName);
        break;
      case "name-desc":
        sorted.sort((a, b) => -byName(a, b));
        break;
      case "due-desc":
        sorted.sort((a, b) => b.due - a.due || byName(a, b));
        break;
      case "due-asc":
        sorted.sort((a, b) => a.due - b.due || byName(a, b));
        break;
      case "billed-asc":
        sorted.sort((a, b) => a.totalBilled - b.totalBilled || byName(a, b));
        break;
      case "purchases-desc":
        sorted.sort(
          (a, b) => b.purchases + b.dueEntries - (a.purchases + a.dueEntries) || byName(a, b),
        );
        break;
      case "recent":
        sorted.sort((a, b) => {
          const at = a.lastPurchase ? new Date(a.lastPurchase).getTime() : 0;
          const bt = b.lastPurchase ? new Date(b.lastPurchase).getTime() : 0;
          return bt - at || byName(a, b);
        });
        break;
      case "billed-desc":
      default:
        sorted.sort((a, b) => b.totalBilled - a.totalBilled || byName(a, b));
        break;
    }
    return sorted;
  }, [customers, customerActivity, custQuery, custStatus, custDueRange, custSort, custDateRange]);

  const clearCustFilters = () => {
    setCustQuery("");
    setCustStatus("all");
    setCustDueRange("any");
    setCustSort("billed-desc");
    setCustDateRange(undefined);
  };
  const custFiltersActive =
    custQuery !== "" ||
    custStatus !== "all" ||
    custDueRange !== "any" ||
    custSort !== "billed-desc" ||
    !!custDateRange?.from;
  const custAdvancedFilterCount =
    (custStatus !== "all" ? 1 : 0) +
    (custDueRange !== "any" ? 1 : 0) +
    (custSort !== "billed-desc" ? 1 : 0) +
    (custDateRange?.from ? 1 : 0);

  // ===== Filter sheet (draft state — commits on Apply) =====
  const [custFilterSheetOpen, setCustFilterSheetOpen] = useState(false);
  const [draftCustStatus, setDraftCustStatus] = useState<typeof custStatus>(custStatus);
  const [draftCustDueRange, setDraftCustDueRange] = useState<typeof custDueRange>(custDueRange);
  const [draftCustSort, setDraftCustSort] = useState<CustSortKey>(custSort);
  const [draftCustDateRange, setDraftCustDateRange] = useState<DateRange | undefined>(custDateRange);
  const draftCustAdvancedFilterCount =
    (draftCustStatus !== "all" ? 1 : 0) +
    (draftCustDueRange !== "any" ? 1 : 0) +
    (draftCustSort !== "billed-desc" ? 1 : 0) +
    (draftCustDateRange?.from ? 1 : 0);
  const handleCustSheetOpenChange = (open: boolean) => {
    if (open) {
      setDraftCustStatus(custStatus);
      setDraftCustDueRange(custDueRange);
      setDraftCustSort(custSort);
      setDraftCustDateRange(custDateRange);
    }
    setCustFilterSheetOpen(open);
  };
  const applyCustDraftFilters = () => {
    setCustStatus(draftCustStatus);
    setCustDueRange(draftCustDueRange);
    setCustSort(draftCustSort);
    setCustDateRange(draftCustDateRange);
    setCustFilterSheetOpen(false);
  };
  const resetCustDraftFilters = () => {
    setDraftCustStatus("all");
    setDraftCustDueRange("any");
    setDraftCustSort("billed-desc");
    setDraftCustDateRange(undefined);
  };

  return (
    <Dialog open={custFilterSheetOpen} onOpenChange={handleCustSheetOpenChange}>
      <div className="space-y-4">
        {/* Top Row: Pill Tab Switcher (left) + Filter Button (right) */}
        <div className="home-card-appear flex items-center gap-2">
          <div
            role="tablist"
            aria-label={v("কাস্টমার ট্যাব")}
            className="grid min-w-0 flex-1 grid-cols-2 gap-1.5 rounded-full bg-brand-100/60 p-1 dark:bg-brand-500/15"
          >
            <button
              type="button"
              role="tab"
              aria-selected={tab === "list"}
              onClick={() => setTab("list")}
              className={cn(
                "flex items-center justify-center rounded-full px-3 py-2.5 text-xs font-semibold transition-colors sm:px-4 sm:text-sm",
                tab === "list"
                  ? "bg-brand-900 text-white"
                  : "text-foreground/75 hover:text-foreground",
              )}
            >
              <span className="truncate">{v("সকল কাস্টমার")}</span>
            </button>
            <button
              type="button"
              role="tab"
              aria-selected={tab === "new"}
              onClick={() => setTab("new")}
              className={cn(
                "flex items-center justify-center rounded-full px-3 py-2.5 text-xs font-semibold transition-colors sm:px-4 sm:text-sm",
                tab === "new"
                  ? "bg-brand-900 text-white"
                  : "text-foreground/75 hover:text-foreground",
              )}
            >
              <span className="truncate">{v("নতুন কাস্টমার")}</span>
            </button>
          </div>

          <DialogTrigger asChild>
            <Button
              variant="outline"
              size="icon"
              className="relative h-11 w-11 shrink-0 rounded-full border border-brand-200 bg-gradient-to-br from-brand-100 to-brand-50 hover:from-brand-200/70 hover:to-brand-100/70 dark:border-brand-500/25 dark:from-brand-500/15 dark:to-brand-500/5"
              aria-label={v("কাস্টমার ফিল্টার খুলুন")}
            >
              <span aria-hidden="true" className="text-base leading-none select-none">⚙️</span>
              {custAdvancedFilterCount > 0 && (
                <Badge
                  variant="default"
                  className={typography(
                    "small",
                    "absolute -right-1 -top-1 h-5 min-w-5 justify-center rounded-full px-1 leading-none text-primary-foreground",
                  )}
                >
                  {custAdvancedFilterCount}
                </Badge>
              )}
            </Button>
          </DialogTrigger>
        </div>

        {tab === "new" ? (
          /* ===== Inline নতুন কাস্টমার Form (Tint Green) ===== */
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
                  {v("নতুন কাস্টমার")}
                </span>
              </div>
            </div>

            <div className="mb-4 flex items-center gap-2 px-5 text-muted-foreground sm:px-6">
              <LiveClock bangla pattern="h:mm:ss a" className="text-xs font-medium tabular-nums" />
            </div>

            <form onSubmit={handleCreateCustomer} className="space-y-4 px-5 pb-6 sm:px-6">
              <div>
                <Label htmlFor="new-cust-name" className="mb-1.5 ml-1 block text-xs font-semibold text-muted-foreground">
                  নাম <span className="text-destructive">*</span>
                </Label>
                <Input
                  id="new-cust-name"
                  value={name}
                  onChange={(e) => setName(e.target.value)}
                  placeholder={v("কাস্টমারের নাম")}
                  maxLength={100}
                  aria-invalid={Boolean(errors.name)}
                  className="h-12 rounded-2xl bg-white dark:bg-white/10"
                />
                {errors.name && (
                  <p className={typography("body-muted", "mt-1 text-destructive")}>{v(errors.name)}</p>
                )}
              </div>

              <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
                <div>
                  <Label htmlFor="new-cust-phone" className="mb-1.5 ml-1 block text-xs font-semibold text-muted-foreground">
                    ফোন নম্বর
                  </Label>
                  <Input
                    id="new-cust-phone"
                    type="tel"
                    inputMode="tel"
                    value={phone}
                    onChange={(e) => setPhone(e.target.value)}
                    placeholder="+880 1XXX XXXXXX"
                    maxLength={20}
                    aria-invalid={Boolean(errors.phone)}
                    className="h-12 rounded-2xl bg-white dark:bg-white/10"
                  />
                  {errors.phone && (
                    <p className={typography("body-muted", "mt-1 text-destructive")}>{errors.phone}</p>
                  )}
                </div>

                <div>
                  <Label htmlFor="new-cust-email" className="mb-1.5 ml-1 block text-xs font-semibold text-muted-foreground">
                    ইমেইল
                  </Label>
                  <Input
                    id="new-cust-email"
                    type="email"
                    value={email}
                    onChange={(e) => setEmail(e.target.value)}
                    placeholder="name@example.com"
                    maxLength={255}
                    aria-invalid={Boolean(errors.email)}
                    className="h-12 rounded-2xl bg-white dark:bg-white/10"
                  />
                  {errors.email && (
                    <p className={typography("body-muted", "mt-1 text-destructive")}>{errors.email}</p>
                  )}
                </div>
              </div>

              <div>
                <Label htmlFor="new-cust-address" className="mb-1.5 ml-1 block text-xs font-semibold text-muted-foreground">
                  ঠিকানা
                </Label>
                <Input
                  id="new-cust-address"
                  value={address}
                  onChange={(e) => setAddress(e.target.value)}
                  placeholder="রাস্তা, শহর"
                  maxLength={200}
                  aria-invalid={Boolean(errors.address)}
                  className="h-12 rounded-2xl bg-white dark:bg-white/10"
                />
                {errors.address && (
                  <p className={typography("body-muted", "mt-1 text-destructive")}>{errors.address}</p>
                )}
              </div>

              <div>
                <Label htmlFor="new-cust-notes" className="mb-1.5 ml-1 block text-xs font-semibold text-muted-foreground">
                  নোট
                </Label>
                <Textarea
                  id="new-cust-notes"
                  value={notes}
                  onChange={(e) => setNotes(e.target.value)}
                  placeholder="পছন্দ, রিমাইন্ডার বা অতিরিক্ত তথ্য…"
                  maxLength={500}
                  rows={3}
                  aria-invalid={Boolean(errors.notes)}
                  className="rounded-2xl bg-white dark:bg-white/10"
                />
                {errors.notes && (
                  <p className={typography("body-muted", "mt-1 text-destructive")}>{errors.notes}</p>
                )}
              </div>

              <Button
                type="submit"
                size="lg"
                className="w-full gap-2 rounded-2xl bg-gradient-to-r from-brand-700 via-brand-600 to-brand-500 font-bold text-white transition-transform hover:from-brand-600 hover:via-brand-500 hover:to-brand-400 active:scale-[0.98]"
              >
                <span aria-hidden="true" className="text-base leading-none select-none">💾</span>
                {v("কাস্টমার সংরক্ষণ করুন")}
              </Button>
            </form>
          </div>
        ) : (
          /* ===== সকল কাস্টমার তালিকা ===== */
          <Card className="min-w-0 rounded-3xl border-0 bg-transparent">
            <CardContent className="px-0 pt-0 sm:px-6">
              <div
                className="mb-4 grid w-full grid-cols-2 gap-1.5 overflow-hidden sm:gap-3"
                role="group"
                aria-label={v("কাস্টমারের মোট")}
              >
                <div
                  style={{ animationDelay: "60ms" }}
                  className="home-card-appear min-w-0 overflow-hidden rounded-2xl border border-brand-200 bg-gradient-to-br from-brand-100 to-brand-50 py-[16px] pl-[21px] pr-1.5 transition-transform duration-200 hover:-translate-y-0.5 sm:px-3 sm:py-[7px] dark:border-brand-500/25 dark:from-brand-500/15 dark:to-brand-500/5"
                  role="group"
                  aria-label={`মোট বিল: ${currency(customers.reduce((s, c) => s + c.totalBilled, 0))}`}
                >
                  <p aria-hidden="true" className={typography("body-muted", "truncate leading-tight")}>
                    মোট বিল
                  </p>
                  <p aria-hidden="true" className={typography("h4", "mt-0.5 truncate tabular-nums text-brand-700 dark:text-brand-300 sm:mt-1")}>
                    {fmtMoney(customers.reduce((s, c) => s + c.totalBilled, 0))}
                  </p>
                </div>
                <div
                  style={{ animationDelay: "110ms" }}
                  className="home-card-appear min-w-0 overflow-hidden rounded-2xl border border-rose-200 bg-gradient-to-br from-rose-100 to-rose-50 py-[16px] pl-[21px] pr-1.5 transition-transform duration-200 hover:-translate-y-0.5 sm:px-3 sm:py-[7px] dark:border-rose-500/25 dark:from-rose-500/15 dark:to-rose-500/5"
                  role="group"
                  aria-label={`মোট বাকি: ${currency(customers.reduce((s, c) => s + c.due, 0))}`}
                >
                  <p aria-hidden="true" className={typography("body-muted", "truncate leading-tight")}>
                    {v("মোট বাকি")}
                  </p>
                  <p
                    aria-hidden="true"
                    className={typography("h4", "mt-0.5 truncate tabular-nums text-destructive sm:mt-1")}
                  >
                    {fmtMoney(customers.reduce((s, c) => s + c.due, 0))}
                  </p>
                </div>
              </div>

              <DialogContent
                style={{ fontFamily: "'Anek Bangla', sans-serif" }}
                className="flex max-h-[85svh] w-[calc(100%-2rem)] flex-col overflow-hidden rounded-3xl border border-brand-200 bg-gradient-to-br from-brand-100 to-brand-50 p-0 dark:border-brand-500/25 dark:from-brand-950 dark:to-brand-900 sm:max-w-md"
                onOpenAutoFocus={(e) => e.preventDefault()}
              >
                <DialogHeader className="px-6 pt-6 text-left">
                  <DialogTitle>{v("কাস্টমার ফিল্টার")}</DialogTitle>
                </DialogHeader>

                <div className="flex-1 space-y-6 overflow-y-auto px-6 pb-6 pt-3">
                  <CustFilterRadioGroup
                    title="স্ট্যাটাস"
                    value={draftCustStatus}
                    onValueChange={(v) => setDraftCustStatus(v as typeof custStatus)}
                    options={[
                      { value: "all", label: "সব স্ট্যাটাস" },
                      { value: "due", label: v("বাকি আছে") },
                      { value: "cleared", label: "পরিশোধিত" },
                    ]}
                  />

                  <CustFilterRadioGroup
                    title={v("বাকির পরিমাণ")}
                    value={draftCustDueRange}
                    onValueChange={(v) => setDraftCustDueRange(v as typeof custDueRange)}
                    options={[
                      { value: "any", label: v("যেকোনো বাকির পরিমাণ") },
                      { value: "gt0", label: `বাকি > ${currency(0)}` },
                      { value: "gt500", label: `বাকি > ${currency(500)}` },
                      { value: "gt2000", label: `বাকি > ${currency(2000)}` },
                    ]}
                  />

                  <CustFilterRadioGroup
                    title="সাজান"
                    value={draftCustSort}
                    onValueChange={(v) => setDraftCustSort(v as CustSortKey)}
                    options={[
                      { value: "billed-desc", label: "মোট বিল · বেশি থেকে কম" },
                      { value: "billed-asc", label: "মোট বিল · কম থেকে বেশি" },
                      { value: "due-desc", label: v("বাকি · বেশি থেকে কম") },
                      { value: "due-asc", label: v("বাকি · কম থেকে বেশি") },
                      { value: "name-asc", label: "নাম · A → Z" },
                      { value: "name-desc", label: "নাম · Z → A" },
                      { value: "purchases-desc", label: "সবচেয়ে বেশি কেনাকাটা" },
                      { value: "recent", label: "সবচেয়ে সাম্প্রতিক কার্যকলাপ" },
                    ]}
                  />

                  <div className="space-y-3">
                    <p className="font-semibold text-foreground">লেনদেনের তারিখের সীমা</p>
                    <Popover>
                      <PopoverTrigger asChild>
                        <Button
                          variant="outline"
                          className={cn(
                            "w-full justify-start gap-2 text-left font-normal",
                            !draftCustDateRange?.from && "text-muted-foreground",
                          )}
                        >
                          <span aria-hidden="true" className="text-sm leading-none select-none">📅</span>
                          {draftCustDateRange?.from ? (
                            draftCustDateRange.to ? (
                              <span className="truncate">
                                {formatDate(draftCustDateRange.from, "LLL d, y")} –{" "}
                                {formatDate(draftCustDateRange.to, "LLL d, y")}
                              </span>
                            ) : (
                              <span className="truncate">
                                {formatDate(draftCustDateRange.from, "LLL d, y")}
                              </span>
                            )
                          ) : (
                            <span>তারিখের পরিসর বাছাই করুন</span>
                          )}
                        </Button>
                      </PopoverTrigger>
                      <PopoverContent className="w-auto p-0" align="start">
                        <Calendar
                          mode="range"
                          selected={draftCustDateRange}
                          onSelect={setDraftCustDateRange}
                          numberOfMonths={1}
                          initialFocus
                          className={cn("p-3 pointer-events-auto")}
                        />
                        {draftCustDateRange?.from && (
                          <div className="flex items-center justify-end border-t p-2">
                            <Button
                              variant="outline"
                              size="sm"
                              onClick={() => setDraftCustDateRange(undefined)}
                              className="gap-1 rounded-md bg-white hover:bg-white"
                            >
                              <span aria-hidden="true" className="text-xs leading-none select-none">✖️</span> তারিখ মুছুন
                            </Button>
                          </div>
                        )}
                      </PopoverContent>
                    </Popover>
                  </div>
                </div>

                <div className="flex flex-col gap-2 border-t bg-background px-6 py-4">
                  {draftCustAdvancedFilterCount > 0 && (
                    <Button
                      variant="outline"
                      onClick={resetCustDraftFilters}
                      className="h-12 w-full gap-2 rounded-xl bg-white hover:bg-white md:h-11"
                    >
                      <span aria-hidden="true" className="text-xs leading-none select-none">✖️</span> ফিল্টার রিসেট করুন
                    </Button>
                  )}
                  <Button
                    onClick={applyCustDraftFilters}
                    className="h-12 w-full gap-2 rounded-xl bg-gradient-to-r from-brand-700 via-brand-600 to-brand-500 font-semibold text-white transition-colors hover:from-brand-600 hover:via-brand-500 hover:to-brand-400 md:h-11"
                  >
                    ফিল্টার প্রয়োগ করুন
                  </Button>
                </div>
              </DialogContent>

              <p className={typography("body-muted", "mb-2")}>
                {filteredCustomers.length} এর মধ্যে {customers.length} জন {v("কাস্টমার")} দেখানো হচ্ছে
              </p>

              {filteredCustomers.length === 0 ? (
                <div className={typography("body-muted", "rounded-2xl border border-brand-200 bg-gradient-to-br from-brand-100 to-brand-50 py-10 text-center dark:border-brand-500/25 dark:from-brand-500/15 dark:to-brand-500/5")}>
                  {customers.length === 0
                    ? v("এখনো কোনো কাস্টমার নেই।")
                    : v("কোনো কাস্টমার ফিল্টারের সাথে মিলছে না।")}
                </div>
              ) : (
                <ul className="space-y-2">
                  {filteredCustomers.map((c, idx) => (
                    <li
                      key={c.name}
                      style={{ animationDelay: `${Math.min(idx, 12) * 45 + 140}ms` }}
                      className="home-card-appear"
                    >
                      <Link
                        to={`/customers/${encodeURIComponent(c.name)}`}
                        className={cn(
                          "flex w-full items-center gap-3 rounded-2xl border px-4 py-[18px] text-left transition-all duration-200 hover:-translate-y-0.5 active:scale-[0.98] sm:px-5 sm:py-[22px]",
                          c.due > 0
                            ? "border-rose-200 bg-gradient-to-br from-rose-100 to-rose-50 dark:border-rose-500/25 dark:from-rose-500/15 dark:to-rose-500/5"
                            : "border-brand-200 bg-gradient-to-br from-brand-100 to-brand-50 dark:border-brand-500/25 dark:from-brand-500/15 dark:to-brand-500/5",
                        )}
                      >
                        <div className="min-w-0 flex-1">
                          <div className="flex items-center justify-between gap-2">
                            <span className="truncate text-sm font-semibold">{c.name}</span>
                            <span className="shrink-0 text-sm font-bold tabular-nums text-brand-600 dark:text-brand-400">
                              {fmtMoney(c.totalBilled)}
                            </span>
                          </div>
                          <div className="mt-0.5 flex items-center justify-between gap-2">
                            <span className="truncate text-xs text-muted-foreground">
                              {c.purchases + c.dueEntries}টি লেনদেন ·{" "}
                              {c.lastPurchase
                                ? formatDate(c.lastPurchase, "MMM d, yyyy")
                                : "কোনো কার্যকলাপ নেই"}
                            </span>
                            <span className="shrink-0 text-xs tabular-nums">
                              {c.due > 0 ? (
                                <span className="font-medium text-destructive">
                                  {v("বাকি")} {fmtMoney(c.due)}
                                </span>
                              ) : (
                                <span className="text-muted-foreground">পরিশোধিত</span>
                              )}
                            </span>
                          </div>
                        </div>
                      </Link>
                    </li>
                  ))}
                </ul>
              )}

              <Button
                type="button"
                size="lg"
                onClick={() => {
                  setTab("new");
                  window.scrollTo({ top: 0, behavior: "smooth" });
                }}
                className="home-card-appear mt-4 h-12 w-full gap-2 rounded-2xl bg-gradient-to-r from-brand-700 via-brand-600 to-brand-500 font-bold text-white transition-all hover:from-brand-600 hover:via-brand-500 hover:to-brand-400 active:scale-[0.98]"
              >
                <svg
                  xmlns="http://www.w3.org/2000/svg"
                  viewBox="0 0 24 24"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="2.5"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                  className="h-5 w-5 shrink-0 text-white"
                  aria-hidden="true"
                >
                  <path d="M5 12h14" />
                  <path d="M12 5v14" />
                </svg>
                <span className="truncate">{v("নতুন কাস্টমার")}</span>
              </Button>
            </CardContent>
          </Card>
        )}
      </div>
    </Dialog>
  );
}

function CustFilterRadioGroup({
  title,
  value,
  onValueChange,
  options,
}: {
  title: string;
  value: string;
  onValueChange: (value: string) => void;
  options: { value: string; label: string }[];
}) {
  const groupId = `cust-filter-${title.toLowerCase().replace(/\s+/g, "-")}`;
  return (
    <div className="space-y-3">
      <p className="font-semibold text-foreground">{title}</p>
      <RadioGroup value={value} onValueChange={onValueChange} className="flex flex-wrap gap-2">
        {options.map((opt) => {
          const id = `${groupId}-${opt.value}`;
          return (
            <div
              key={opt.value}
              className="inline-flex items-center gap-2 rounded-md border bg-card px-3 py-2 transition-colors hover:bg-accent"
            >
              <RadioGroupItem id={id} value={opt.value} />
              <Label htmlFor={id} className="cursor-pointer font-normal">
                {opt.label}
              </Label>
            </div>
          );
        })}
      </RadioGroup>
    </div>
  );
}
