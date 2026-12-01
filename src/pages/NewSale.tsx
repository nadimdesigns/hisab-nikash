import AppLayout from "@/components/AppLayout";
import NewInvoiceCard from "@/components/NewInvoiceCard";
import SimpleEntryCard from "@/components/SimpleEntryCard";
import SamityEntryCard from "@/components/SamityEntryCard";
import SalonEntryCard from "@/components/SalonEntryCard";
import EducationEntryCard from "@/components/EducationEntryCard";
import { useSearchParams } from "react-router-dom";
import { cn } from "@/lib/utils";
import { useBusinessProfile } from "@/lib/businessProfile";

export default function NewSale() {
  const { p: profile, v } = useBusinessProfile();
  // Personal -> SimpleEntryCard; samity -> SamityEntryCard; salon -> SalonEntryCard; education -> EducationEntryCard.
  const simple = profile.key === "personal";
  const samity = profile.key === "samity";
  const salon = profile.key === "salon";
  const education = profile.key === "education";
  const greenCashTab = simple || samity || salon || education;
  const [params, setParams] = useSearchParams();
  const isCredit = params.get("mode") === "credit";

  const setMode = (mode: "cash" | "credit") => {
    const next = new URLSearchParams(params);
    next.set("mode", mode);
    setParams(next, { replace: true });
  };

  const pageTitle = simple
    ? isCredit
      ? "খরচ"
      : "নগদ আয়"
    : samity
      ? isCredit
        ? "উত্তোলন"
        : "চাঁদা জমা"
      : salon
        ? isCredit
          ? "সেলুন খরচ"
          : "নগদ বিল"
        : education
          ? isCredit
            ? "প্রতিষ্ঠান খরচ"
            : "ফি আদায়"
          : v(isCredit ? "বাকি বিক্রি" : "নগদ বিক্রি");

  const firstTabLabel = samity ? "চাঁদা জমা" : salon ? "নগদ বিল" : education ? "ফি আদায়" : v("নগদ বিক্রি");
  const secondTabLabel = simple || salon || education ? "খরচ" : samity ? "উত্তোলন" : v("বাকি বিক্রি");

  return (
    <AppLayout title={pageTitle}>
      <div className="space-y-4">
        {/* Pill Tab Switcher */}
        <div
          role="tablist"
          aria-label={v("বিক্রির ধরন")}
          className={cn(
            "home-card-appear grid grid-cols-2 gap-2 rounded-full p-1 transition-colors",
            isCredit
              ? "bg-rose-100/70 dark:bg-rose-500/15"
              : greenCashTab
                ? "bg-emerald-100/70 dark:bg-emerald-500/15"
                : "bg-brand-100/60 dark:bg-brand-500/15",
          )}
        >
          <button
            type="button"
            role="tab"
            aria-selected={!isCredit}
            onClick={() => setMode("cash")}
            className={cn(
              "flex items-center justify-center rounded-full px-4 py-2.5 text-sm font-semibold transition-colors",
              !isCredit
                ? greenCashTab
                  ? "bg-emerald-700 text-white"
                  : "bg-brand-900 text-white"
                : "text-foreground/75 hover:text-foreground",
            )}
          >
            <span>{firstTabLabel}</span>
          </button>
          <button
            type="button"
            role="tab"
            aria-selected={isCredit}
            onClick={() => setMode("credit")}
            className={cn(
              "flex items-center justify-center rounded-full px-4 py-2.5 text-sm font-semibold transition-colors",
              isCredit
                ? "bg-rose-600 text-white"
                : "text-foreground/75 hover:text-foreground",
            )}
          >
            <span>{secondTabLabel}</span>
          </button>
        </div>

        {simple ? (
          <SimpleEntryCard mode={isCredit ? "expense" : "cash"} />
        ) : samity ? (
          <SamityEntryCard mode={isCredit ? "withdraw" : "deposit"} />
        ) : salon ? (
          <SalonEntryCard mode={isCredit ? "expense" : "bill"} />
        ) : education ? (
          <EducationEntryCard mode={isCredit ? "expense" : "fee"} />
        ) : (
          <NewInvoiceCard title={isCredit ? "Due Sale" : "Cash Sale"} />
        )}
      </div>
    </AppLayout>
  );
}
