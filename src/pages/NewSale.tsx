import AppLayout from "@/components/AppLayout";
import NewInvoiceCard from "@/components/NewInvoiceCard";
import SimpleEntryCard from "@/components/SimpleEntryCard";
import { useSearchParams } from "react-router-dom";
import { cn } from "@/lib/utils";
import { useBusinessProfile } from "@/lib/businessProfile";

export default function NewSale() {
  const { p: profile, v } = useBusinessProfile();
  // Personal / family accounts record income with just a name and an amount (green for income, rose for expenses).
  const simple = profile.key === "personal";
  const [params, setParams] = useSearchParams();
  const isCredit = params.get("mode") === "credit";

  const setMode = (mode: "cash" | "credit") => {
    const next = new URLSearchParams(params);
    next.set("mode", mode);
    setParams(next, { replace: true });
  };

  return (
    <AppLayout title={simple ? (isCredit ? "খরচ" : "নগদ আয়") : v(isCredit ? "বাকি বিক্রি" : "নগদ বিক্রি")}>
      <div className="space-y-4">
        {/* Pill Tab Switcher: নগদ বিক্রি | বাকি বিক্রি */}
        <div
          role="tablist"
          aria-label={v("বিক্রির ধরন")}
          className={cn(
            "home-card-appear grid grid-cols-2 gap-2 rounded-full p-1 transition-colors",
            isCredit
              ? "bg-rose-100/70 dark:bg-rose-500/15"
              : simple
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
                ? simple
                  ? "bg-emerald-700 text-white"
                  : "bg-brand-900 text-white"
                : "text-foreground/75 hover:text-foreground",
            )}
          >
            <span>{v("নগদ বিক্রি")}</span>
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
            <span>{simple ? "খরচ" : v("বাকি বিক্রি")}</span>
          </button>
        </div>

        {simple ? (
          <SimpleEntryCard mode={isCredit ? "expense" : "cash"} />
        ) : (
          <NewInvoiceCard title={isCredit ? "Due Sale" : "Cash Sale"} />
        )}
      </div>
    </AppLayout>
  );
}
