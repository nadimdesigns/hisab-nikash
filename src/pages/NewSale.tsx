import AppLayout from "@/components/AppLayout";
import NewInvoiceCard from "@/components/NewInvoiceCard";
import SimpleEntryCard from "@/components/SimpleEntryCard";
import SamityEntryCard from "@/components/SamityEntryCard";
import SalonEntryCard from "@/components/SalonEntryCard";
import EducationEntryCard from "@/components/EducationEntryCard";
import { PaymentEntryCard, PurchaseEntryCard } from "@/components/AccountingEntryForms";
import { useSearchParams } from "react-router-dom";
import { cn } from "@/lib/utils";
import { useBusinessProfile } from "@/lib/businessProfile";

type SaleMode = "cash" | "credit" | "payment" | "purchase";

export default function NewSale() {
  const { p: profile, v } = useBusinessProfile();
  // Personal -> SimpleEntryCard; samity -> SamityEntryCard; salon -> SalonEntryCard; education -> EducationEntryCard.
  const simple = profile.key === "personal";
  const samity = profile.key === "samity";
  const salon = profile.key === "salon";
  const education = profile.key === "education";
  const isTwoTabProfile = simple || samity || salon || education;

  const [params, setParams] = useSearchParams();
  const rawMode = params.get("mode");
  const mode: SaleMode = isTwoTabProfile
    ? rawMode === "credit"
      ? "credit"
      : "cash"
    : rawMode === "credit" || rawMode === "payment" || rawMode === "purchase"
      ? rawMode
      : "cash";
  const isCredit = mode === "credit";
  const isRoseTone = mode === "credit" || mode === "purchase";

  const setMode = (nextMode: SaleMode) => {
    const next = new URLSearchParams(params);
    next.set("mode", nextMode);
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
          : mode === "payment"
            ? "টাকা জমা"
            : mode === "purchase"
              ? v("ক্রয় / খরচ")
              : v(isCredit ? "বাকি বিক্রি" : "নগদ বিক্রি");

  const firstTabLabel = samity ? "চাঁদা জমা" : salon ? "নগদ বিল" : education ? "ফি আদায়" : v("নগদ বিক্রি");
  const secondTabLabel = simple || salon || education ? "খরচ" : samity ? "উত্তোলন" : v("বাকি বিক্রি");

  return (
    <AppLayout title={pageTitle}>
      <div className="space-y-4">
        {isTwoTabProfile ? (
          <div
            role="tablist"
            aria-label={v("বিক্রির ধরন")}
            className={cn(
              "home-card-appear grid grid-cols-2 gap-2 rounded-full p-1 transition-colors",
              isCredit
                ? "bg-rose-100/70 dark:bg-rose-500/15"
                : "bg-emerald-100/70 dark:bg-emerald-500/15",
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
                  ? "bg-emerald-700 text-white"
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
        ) : (
          /* Shop 4-tab switcher: নগদ বিক্রি | বাকি বিক্রি | টাকা জমা | ক্রয় / খরচ */
          <div
            role="tablist"
            aria-label={v("বিক্রির ধরন")}
            className={cn(
              "home-card-appear flex items-center gap-1 overflow-x-auto rounded-full p-1 transition-colors [scrollbar-width:none] [&::-webkit-scrollbar]:hidden",
              isRoseTone
                ? "bg-rose-100/70 dark:bg-rose-500/15"
                : "bg-brand-100/60 dark:bg-brand-500/15",
            )}
          >
            {(
              [
                { id: "cash", label: v("নগদ বিক্রি"), rose: false },
                { id: "credit", label: v("বাকি বিক্রি"), rose: true },
                { id: "payment", label: "টাকা জমা", rose: false },
                { id: "purchase", label: v("ক্রয় / খরচ"), rose: true },
              ] as const
            ).map((t) => {
              const active = mode === t.id;
              return (
                <button
                  key={t.id}
                  type="button"
                  role="tab"
                  aria-selected={active}
                  onClick={() => setMode(t.id)}
                  className={cn(
                    "flex shrink-0 flex-1 items-center justify-center whitespace-nowrap rounded-full px-3 py-2 text-xs font-semibold transition-colors sm:px-4 sm:py-2.5 sm:text-sm",
                    active
                      ? t.rose
                        ? "bg-rose-600 text-white shadow-sm"
                        : "bg-brand-900 text-white shadow-sm"
                      : "text-foreground/75 hover:text-foreground",
                  )}
                >
                  <span>{t.label}</span>
                </button>
              );
            })}
          </div>
        )}

        {simple ? (
          <SimpleEntryCard mode={isCredit ? "expense" : "cash"} />
        ) : samity ? (
          <SamityEntryCard mode={isCredit ? "withdraw" : "deposit"} />
        ) : salon ? (
          <SalonEntryCard mode={isCredit ? "expense" : "bill"} />
        ) : education ? (
          <EducationEntryCard mode={isCredit ? "expense" : "fee"} />
        ) : mode === "payment" ? (
          <PaymentEntryCard />
        ) : mode === "purchase" ? (
          <PurchaseEntryCard />
        ) : (
          <NewInvoiceCard title={isCredit ? "Due Sale" : "Cash Sale"} />
        )}
      </div>
    </AppLayout>
  );
}
