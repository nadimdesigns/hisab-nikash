import { useEffect, useState } from "react";
import { Button } from "@/components/ui/button";
import type { OnboardingProductTemplate } from "@/lib/onboardingData";
import { unitLabel } from "@/lib/copy";
import { bnNumber, currency } from "@/lib/format";
import { cn } from "@/lib/utils";
import { typography } from "@/lib/typography";

/**
 * Multi-select checklist of suggested catalog products rendered inside an empty
 * shop category tab on /stocks so the owner can pick only the items they sell.
 */
export function CategoryProductPicker({
  category,
  items,
  onAddSelected,
  preview = false,
}: {
  category: string;
  items: OnboardingProductTemplate[];
  onAddSelected: (selected: OnboardingProductTemplate[]) => void;
  preview?: boolean;
}) {
  const [selectedIds, setSelectedIds] = useState<string[]>([]);

  // Reset selection when switching between empty category tabs.
  useEffect(() => {
    setSelectedIds([]);
  }, [category]);

  const allSelected = items.length > 0 && selectedIds.length === items.length;

  const toggle = (id: string) => {
    setSelectedIds((prev) => (prev.includes(id) ? prev.filter((x) => x !== id) : [...prev, id]));
  };

  const toggleAll = () => {
    setSelectedIds(allSelected ? [] : items.map((i) => i.id));
  };

  const handleConfirm = () => {
    if (preview || selectedIds.length === 0) return;
    const chosen = items.filter((i) => selectedIds.includes(i.id));
    onAddSelected(chosen);
    setSelectedIds([]);
  };

  return (
    <div className="home-card-appear space-y-3 rounded-3xl border border-brand-200 bg-gradient-to-br from-brand-100/80 to-brand-50/70 p-4 sm:p-5 dark:border-brand-500/25 dark:from-brand-500/15 dark:to-brand-500/5">
      <div className="flex items-start justify-between gap-3">
        <div className="min-w-0">
          <h3 className={typography("body-strong", "text-foreground")}>
            {category} — পণ্য বাছাই করুন
          </h3>
          <p className={typography("body-muted", "mt-0.5 text-xs")}>
            আপনার দোকানে যে পণ্যগুলো আছে টিক দিন, তারপর এক ক্লিকে স্টকে যোগ করুন
          </p>
        </div>
        <button
          type="button"
          onClick={toggleAll}
          className="shrink-0 rounded-full border border-brand-300 bg-white/80 px-3 py-1.5 text-xs font-semibold text-brand-800 transition-colors hover:bg-white dark:border-brand-500/30 dark:bg-white/10 dark:text-brand-200"
        >
          {allSelected ? "সব বাদ দিন" : "সব বাছাই করুন"}
        </button>
      </div>

      <ul className="grid gap-2 sm:grid-cols-2">
        {items.map((item) => {
          const checked = selectedIds.includes(item.id);
          return (
            <li key={item.id}>
              <button
                type="button"
                role="checkbox"
                aria-checked={checked}
                onClick={() => toggle(item.id)}
                className={cn(
                  "flex w-full items-center gap-3 rounded-2xl border px-3.5 py-3 text-left transition-all active:scale-[0.98]",
                  checked
                    ? "border-brand-600 bg-brand-600/10 ring-1 ring-brand-600/40 dark:bg-brand-500/20"
                    : "border-border/80 bg-white/85 hover:border-brand-300 hover:bg-white dark:bg-white/5",
                )}
              >
                <span
                  aria-hidden="true"
                  className={cn(
                    "flex h-5 w-5 shrink-0 items-center justify-center rounded-md border text-[11px] font-bold transition-colors",
                    checked
                      ? "border-brand-600 bg-brand-600 text-white"
                      : "border-muted-foreground/40 bg-white dark:bg-white/10",
                  )}
                >
                  {checked ? "✓" : ""}
                </span>

                <div className="min-w-0 flex-1">
                  <p className="truncate text-sm font-semibold text-foreground">{item.name}</p>
                  <p className="mt-0.5 text-xs text-muted-foreground tabular-nums">
                    {unitLabel(item.unit)} · ক্রয় {currency(item.costPrice)} · বিক্রয় {currency(item.sellPrice)}
                  </p>
                </div>
              </button>
            </li>
          );
        })}
      </ul>

      <Button
        type="button"
        size="lg"
        disabled={!preview && selectedIds.length === 0}
        onClick={handleConfirm}
        className="h-12 w-full rounded-2xl bg-gradient-to-r from-brand-700 via-brand-600 to-brand-500 font-bold text-white transition-all hover:from-brand-600 hover:via-brand-500 hover:to-brand-400 active:scale-[0.98]"
      >
        {selectedIds.length > 0
          ? `${bnNumber(selectedIds.length)}টি পণ্য স্টকে যোগ করুন`
          : "কমপক্ষে ১টি পণ্য বাছাই করুন"}
      </Button>
    </div>
  );
}
