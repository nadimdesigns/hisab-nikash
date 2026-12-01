import { useEffect, useMemo, useRef, useState } from "react";
import { useSearchParams } from "react-router-dom";
import AppLayout from "@/components/AppLayout";
import InventoryPanel from "@/components/inventory/InventoryPanel";
import { Button } from "@/components/ui/button";
import { Dialog, DialogContent, DialogHeader, DialogTitle, DialogTrigger } from "@/components/ui/dialog";
import { RadioGroup, RadioGroupItem } from "@/components/ui/radio-group";
import { Label } from "@/components/ui/label";
import { Badge } from "@/components/ui/badge";
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuLabel,
  DropdownMenuSeparator,
  DropdownMenuTrigger,
} from "@/components/ui/dropdown-menu";
import { useShop } from "@/store/shop";
import {
  filterAndSortProducts,
  type ExpiryFilter,
  type SortKey,
  type StockFilter,
} from "@/lib/inventoryFilters";
import { exportInventoryCSV, exportInventoryPDF } from "@/lib/inventoryExport";
import { toast } from "@/hooks/use-toast";
import { dataKey } from "@/lib/demoMode";
import { usePersistentState } from "@/hooks/use-persistent-state";
import { typography, BODY_TEXT } from "@/lib/typography";
import { cn } from "@/lib/utils";
import { useBusinessProfile } from "@/lib/businessProfile";
import { getCurrentShopType, getShopCatalog } from "@/lib/shopCatalog";
import { CategoryProductPicker } from "@/components/inventory/CategoryProductPicker";
import type { OnboardingProductTemplate } from "@/lib/onboardingData";
import { bnNumber } from "@/lib/format";

const STOCK_VALUES: StockFilter[] = ["all", "low", "out", "in"];
const EXPIRY_VALUES: ExpiryFilter[] = ["all", "expired", "3", "7", "30"];
const SORT_VALUES: SortKey[] = [
  "name-asc",
  "name-desc",
  "price-asc",
  "price-desc",
  "stock-asc",
  "stock-desc",
  "expiry-asc",
  "newest",
  "oldest",
];

/** Most recently added or edited product first. */
const DEFAULT_SORT: SortKey = "newest";
const isString = (v: unknown): v is string => typeof v === "string";
const isStock = (v: unknown): v is StockFilter =>
  typeof v === "string" && (STOCK_VALUES as string[]).includes(v);
const isExpiry = (v: unknown): v is ExpiryFilter =>
  typeof v === "string" && (EXPIRY_VALUES as string[]).includes(v);
const isSort = (v: unknown): v is SortKey =>
  typeof v === "string" && (SORT_VALUES as string[]).includes(v);

export default function Inventory() {
  const { p: profile, v } = useBusinessProfile();
  const [query, setQuery] = usePersistentState<string>(dataKey("inv.query"), "", isString);
  // Not persisted: the stock page always opens on "সব ক্যাটাগরি" (a remembered category from another
  // shop used to make a new account's stock page look empty).
  const [category, setCategory] = useState<string>("all");
  const [stockFilter, setStockFilter] = usePersistentState<StockFilter>(dataKey("inv.stock"), "all", isStock);
  const [expiryFilter, setExpiryFilter] = usePersistentState<ExpiryFilter>(dataKey("inv.expiry"), "all", isExpiry);
  const [sort, setSort] = usePersistentState<SortKey>(dataKey("inv.sort.v2"), DEFAULT_SORT, isSort);
  const [addOpen, setAddOpen] = useState(false);

  // Auto-open the add-product dialog when arriving via ?new=1 (bottom nav).
  useEffect(() => {
    if (searchParams.get("new") === "1") setAddOpen(true);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  // Filter sheet draft state — changes only commit to the active filters
  // when the user presses "ফিল্টার প্রয়োগ করুন". Drafts are seeded from the
  // current values whenever the sheet opens.
  const [filterSheetOpen, setFilterSheetOpen] = useState(false);
  const [draftStock, setDraftStock] = useState<StockFilter>(stockFilter);
  const [draftExpiry, setDraftExpiry] = useState<ExpiryFilter>(expiryFilter);
  const [draftSort, setDraftSort] = useState<SortKey>(sort);
  const draftAdvancedFilterCount =
    (draftStock !== "all" ? 1 : 0) +
    (draftExpiry !== "all" ? 1 : 0) +
    (draftSort !== "name-asc" ? 1 : 0);
  const handleSheetOpenChange = (open: boolean) => {
    if (open) {
      setDraftStock(stockFilter);
      setDraftExpiry(expiryFilter);
      setDraftSort(sort);
    }
    setFilterSheetOpen(open);
  };
  const applyDraftFilters = () => {
    setStockFilter(draftStock);
    setExpiryFilter(draftExpiry);
    setSort(draftSort);
    setFilterSheetOpen(false);
  };
  const resetDraftFilters = () => {
    setDraftStock("all");
    setDraftExpiry("all");
    setDraftSort("name-asc");
  };
  const [searchParams, setSearchParams] = useSearchParams();
  const focusId = searchParams.get("focus");
  const editOnFocus = searchParams.get("edit") === "1";
  const handleFocusHandled = () => {
    if (!searchParams.has("focus") && !searchParams.has("edit")) return;
    const next = new URLSearchParams(searchParams);
    next.delete("focus");
    next.delete("edit");
    setSearchParams(next, { replace: true });
  };
  const { products, addProduct } = useShop();

  const shopCatalog = useMemo(
    () => (profile.tracksStock ? getShopCatalog(getCurrentShopType()) : []),
    [profile.tracksStock, profile.key],
  );

  const catalogByCategory = useMemo(() => {
    const map = new Map<string, OnboardingProductTemplate[]>();
    shopCatalog.forEach((group) => map.set(group.category, group.items));
    return map;
  }, [shopCatalog]);

  const categories = useMemo(() => {
    const ordered: string[] = [];
    const seen = new Set<string>();
    // Show all dedicated categories for this shop type first (even when empty).
    shopCatalog.forEach((group) => {
      if (!seen.has(group.category)) {
        seen.add(group.category);
        ordered.push(group.category);
      }
    });
    const extra: string[] = [];
    products.forEach((m) => {
      const c = m.category?.trim();
      if (c && !seen.has(c)) {
        seen.add(c);
        extra.push(c);
      }
    });
    return [...ordered, ...extra.sort()];
  }, [products, shopCatalog]);

  // The chosen category no longer exists (last product of it deleted/renamed): back to all.
  useEffect(() => {
    if (category !== "all" && !categories.includes(category)) setCategory("all");
  }, [category, categories]);

  const categoryCounts = useMemo(() => {
    const map = new Map<string, number>();
    products.forEach((m) => {
      const cat = m.category?.trim();
      if (cat) map.set(cat, (map.get(cat) ?? 0) + 1);
    });
    return map;
  }, [products]);

  const handleAddFromCatalog = (selected: OnboardingProductTemplate[]) => {
    const expiryDate = new Date();
    expiryDate.setMonth(expiryDate.getMonth() + 10);
    const expiry = expiryDate.toISOString().slice(0, 10);
    selected.forEach((t, idx) => {
      addProduct({
        name: t.name,
        sku: `${t.category.slice(0, 3).toUpperCase()}-${Date.now().toString(36).slice(-3)}-${idx + 1}`,
        category: t.category,
        unit: t.unit,
        batch: "",
        expiry,
        stock: t.initialStock,
        reorderLevel: t.reorderLevel,
        costPrice: t.costPrice,
        sellPrice: t.sellPrice,
      });
    });
    toast({
      title: `${bnNumber(selected.length)}টি পণ্য স্টকে যোগ হয়েছে`,
      description: `${selected[0]?.category ?? ""} ক্যাটাগরিতে যুক্ত করা হয়েছে।`,
    });
  };

  const [quickCustomItem, setQuickCustomItem] = useState("");

  const handleAddQuickCustomItem = () => {
    const name = quickCustomItem.trim();
    if (!name) return;
    handleAddFromCatalog([
      {
        id: `custom-${Date.now().toString(36)}`,
        name,
        category: "অন্যান্য",
        unit: "piece",
        costPrice: 0,
        sellPrice: 0,
        initialStock: 1,
        reorderLevel: 5,
      },
    ]);
    setQuickCustomItem("");
  };

  const tabListRef = useRef<HTMLDivElement>(null);

  const categoryOptions = useMemo(() => [
    { value: "all", label: "সব ক্যাটাগরি", count: products.length },
    ...categories.map((c) => ({ value: c, label: c, count: categoryCounts.get(c) ?? 0 })),
  ], [products.length, categories, categoryCounts]);

  // Auto-scroll so that any active pill (except the 1st "সব ক্যাটাগরি") appears as the 2nd visible pill
  useEffect(() => {
    const container = tabListRef.current;
    if (!container) return;

    const activeIndex = categoryOptions.findIndex((opt) => opt.value === category);
    if (activeIndex <= 0) {
      container.scrollTo({ left: 0, behavior: "smooth" });
      return;
    }

    const frameId = requestAnimationFrame(() => {
      const buttons = container.querySelectorAll<HTMLButtonElement>("button[role='tab']");
      const prevButton = buttons[activeIndex - 1];
      if (prevButton) {
        const prevOffset = prevButton.offsetParent === container
          ? prevButton.offsetLeft
          : prevButton.offsetLeft - container.offsetLeft;
        const targetScroll = prevOffset - 4; // Account for container padding (p-1 = 4px)
        container.scrollTo({ left: Math.max(0, targetScroll), behavior: "smooth" });
      }
    });

    return () => cancelAnimationFrame(frameId);
  }, [category, categoryOptions]);

  const filtersActive =
    query !== "" ||
    category !== "all" ||
    stockFilter !== "all" ||
    expiryFilter !== "all" ||
    sort !== DEFAULT_SORT;

  // Number of advanced filters (those exposed in the slide-out panel) that
  // differ from defaults. Used to decorate the filter icon with a counter.
  const advancedFilterCount =
    (stockFilter !== "all" ? 1 : 0) +
    (expiryFilter !== "all" ? 1 : 0) +
    (sort !== DEFAULT_SORT ? 1 : 0);

  const clearFilters = () => {
    setQuery("");
    setCategory("all");
    setStockFilter("all");
    setExpiryFilter("all");
    setSort(DEFAULT_SORT);
  };

  // When the user lands here from the global quick-search with a ?focus=<id>,
  // clear any active filters so the targeted row is guaranteed to be visible
  // before the panel scrolls/highlights it.
  useEffect(() => {
    if (!focusId) return;
    setQuery("");
    setCategory("all");
    setStockFilter("all");
    setExpiryFilter("all");
    // Keep the user's chosen sort.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [focusId]);

  const filteredForExport = useMemo(
    () =>
      filterAndSortProducts(products, {
        query,
        category,
        stockFilter,
        expiryFilter,
        sort,
      }),
    [products, query, category, stockFilter, expiryFilter, sort],
  );

  const handleExport = async (format: "csv" | "pdf") => {
    if (filteredForExport.length === 0) {
      toast({
        title: "এক্সপোর্ট করার মতো কিছু নেই",
        description: v("বর্তমান ফিল্টারের সাথে কোনো পণ্য মেলে না।"),
        variant: "destructive",
      });
      return;
    }
    try {
      if (format === "csv") exportInventoryCSV(filteredForExport);
      else await exportInventoryPDF(filteredForExport);
      toast({
        title: `${filteredForExport.length}টি আইটেম এক্সপোর্ট হয়েছে`,
        description: `ইনভেন্টরি রিপোর্ট ${format.toUpperCase()} হিসেবে সংরক্ষিত হয়েছে।`,
      });
    } catch (e) {
      toast({
        title: "এক্সপোর্ট ব্যর্থ হয়েছে",
        description: e instanceof Error ? e.message : "অজানা ত্রুটি",
        variant: "destructive",
      });
    }
  };

  return (
    <AppLayout title={profile.nav.items}>
      <div className="mb-4">
        <Dialog open={filterSheetOpen} onOpenChange={handleSheetOpenChange}>
          <div className="flex items-center gap-2">
            {/* Horizontal Scrolling Pill Tab Bar for Categories */}
            <div
              ref={tabListRef}
              role="tablist"
              aria-label="ক্যাটাগরি"
              style={{ animationDelay: "60ms" }}
              className="home-card-appear relative flex min-w-0 flex-1 items-center gap-1.5 overflow-x-auto rounded-full bg-brand-100/60 p-1 [scrollbar-width:none] [&::-webkit-scrollbar]:hidden dark:bg-brand-500/15"
            >
              {categoryOptions.map((opt) => {
                const active = category === opt.value;
                return (
                  <button
                    key={opt.value}
                    type="button"
                    role="tab"
                    aria-selected={active}
                    onClick={() => setCategory(opt.value)}
                    className={cn(
                      "inline-flex shrink-0 items-center gap-1.5 whitespace-nowrap rounded-full px-3.5 py-2 text-xs font-semibold transition-colors sm:text-sm",
                      active
                        ? "bg-brand-900 text-white"
                        : "text-foreground/75 hover:text-foreground",
                    )}
                  >
                    <span>{opt.label}</span>
                    {active && (
                      <span className="inline-flex h-5 min-w-5 shrink-0 items-center justify-center rounded-full bg-white/25 px-1 text-[11px] font-bold leading-none tabular-nums">
                        {opt.count}
                      </span>
                    )}
                  </button>
                );
              })}
            </div>

            <DialogTrigger asChild>
              <Button
                variant="outline"
                size="icon"
                className="relative h-11 w-11 shrink-0 rounded-full border border-brand-200 bg-gradient-to-br from-brand-100 to-brand-50 hover:from-brand-200/70 hover:to-brand-100/70 dark:border-brand-500/[0.125] dark:from-brand-500/15 dark:to-brand-500/5"
                aria-label="ফিল্টার খুলুন"
              >
                <span aria-hidden="true" className="text-base leading-none select-none">⚙️</span>
                {advancedFilterCount > 0 && (
                  <Badge
                    variant="default"
                    className={typography(
                      "small",
                      "absolute -right-1 -top-1 h-5 min-w-5 justify-center rounded-full px-1 leading-none text-primary-foreground",
                    )}
                  >
                    {advancedFilterCount}
                  </Badge>
                )}
              </Button>
            </DialogTrigger>
          </div>

          <DialogContent
            style={{ fontFamily: "'Anek Bangla', sans-serif" }}
            className="flex max-h-[85svh] w-[calc(100%-2rem)] flex-col overflow-hidden rounded-3xl border border-brand-200 bg-gradient-to-br from-brand-100 to-brand-50 p-0 dark:border-brand-500/[0.125] dark:from-brand-950 dark:to-brand-900 sm:max-w-md"
            onOpenAutoFocus={(e) => e.preventDefault()}
          >
            <DialogHeader className="px-6 pt-6 text-left">
              <DialogTitle>{"স্টক আইটেম ফিল্টার করুন"}</DialogTitle>
            </DialogHeader>

            <div className="flex-1 space-y-6 overflow-y-auto px-6 pb-6 pt-3">
              {profile.tracksStock && (
              <FilterRadioGroup
                title="স্টক অবস্থা"
                value={draftStock}
                onValueChange={(v) => setDraftStock(v as StockFilter)}
                options={[
                  { value: "all", label: "সব স্টক" },
                  { value: "low", label: "কম স্টক (≤ রিঅর্ডার)" },
                  { value: "out", label: "স্টক শেষ" },
                  { value: "in", label: "স্টকে আছে" },
                ]}
              />
              )}

              {profile.tracksStock && (
              <FilterRadioGroup
                title="মেয়াদ"
                value={draftExpiry}
                onValueChange={(v) => setDraftExpiry(v as ExpiryFilter)}
                options={[
                  { value: "all", label: "যেকোনো মেয়াদ" },
                  { value: "expired", label: "মেয়াদোত্তীর্ণ" },
                  { value: "3", label: "৩ দিনের মধ্যে মেয়াদ শেষ" },
                  { value: "7", label: "৭ দিনের মধ্যে মেয়াদ শেষ" },
                  { value: "30", label: "৩০ দিনের মধ্যে মেয়াদ শেষ" },
                ]}
              />
              )}

              <FilterRadioGroup
                title="সাজান"
                value={draftSort}
                onValueChange={(v) => setDraftSort(v as SortKey)}
                options={[
                  { value: "name-asc", label: "নাম · A → Z" },
                  { value: "name-desc", label: "নাম · Z → A" },
                  { value: "price-asc", label: "দাম · কম থেকে বেশি" },
                  { value: "price-desc", label: "দাম · বেশি থেকে কম" },
                  ...(profile.tracksStock
                    ? [
                        { value: "stock-asc", label: "স্টক · কম থেকে বেশি" },
                        { value: "stock-desc", label: "স্টক · বেশি থেকে কম" },
                        { value: "expiry-asc", label: "মেয়াদ · আগে যেটি শেষ হবে" },
                      ]
                    : []),
                  { value: "newest", label: "নতুন আগে" },
                  { value: "oldest", label: "পুরোনো আগে" },
                ]}
              />
            </div>

            <div className="flex flex-col gap-2 border-t bg-background px-6 py-4">
              {draftAdvancedFilterCount > 0 && (
                <Button
                  variant="outline"
                  onClick={resetDraftFilters}
                  className="h-12 w-full gap-2 rounded-xl bg-white hover:bg-white md:h-11"
                >
                  <span aria-hidden="true" className="text-xs leading-none select-none">✖️</span> ফিল্টার রিসেট করুন
                </Button>
              )}
              <Button
                onClick={applyDraftFilters}
                className="h-12 w-full gap-2 rounded-xl bg-gradient-to-r from-brand-700 via-brand-600 to-brand-500 font-semibold text-white transition-colors hover:from-brand-600 hover:via-brand-500 hover:to-brand-400 md:h-11"
              >
                ফিল্টার প্রয়োগ করুন
              </Button>
            </div>
          </DialogContent>
        </Dialog>
      </div>
      {(() => {
        const activeCatalogItems = category !== "all" ? (catalogByCategory.get(category) ?? []) : [];
        const isBlankCatalogCategory =
          category !== "all" && (categoryCounts.get(category) ?? 0) === 0 && activeCatalogItems.length > 0;
        const hasSearchOrFilter = Boolean(query.trim()) || stockFilter !== "all" || expiryFilter !== "all";
        const showCategoryGrid = category === "all" && !hasSearchOrFilter && categories.length > 0;

        return (
          <>
            {isBlankCatalogCategory ? (
              <CategoryProductPicker
                category={category}
                items={activeCatalogItems}
                onAddSelected={handleAddFromCatalog}
              />
            ) : showCategoryGrid ? (
              <div className="home-card-appear space-y-3 rounded-3xl border border-brand-200 bg-gradient-to-br from-brand-100/80 to-brand-50/70 p-4 sm:p-5 dark:border-brand-500/[0.125] dark:from-brand-500/15 dark:to-brand-500/5">
                <div>
                  <h3 className={typography("body-strong", "text-foreground")}>
                    {products.length === 0 ? "ক্যাটাগরি বেছে পণ্য যোগ করুন" : "সব ক্যাটাগরি"}
                  </h3>
                  <p className={typography("body-muted", "mt-0.5 text-xs")}>
                    {products.length === 0
                      ? "যেকোনো ক্যাটাগরিতে ট্যাপ করে আপনার দোকানের পণ্যগুলো একসাথে সিলেক্ট করুন"
                      : "যেকোনো ক্যাটাগরিতে ট্যাপ করে সেই ক্যাটাগরির পণ্য দেখুন বা যোগ করুন"}
                  </p>
                </div>
                <div className="grid grid-cols-2 gap-2 sm:grid-cols-3">
                  {categories.map((catName) => {
                    const count = categoryCounts.get(catName) ?? 0;
                    return (
                      <button
                        key={catName}
                        type="button"
                        onClick={() => setCategory(catName)}
                        className="flex items-center justify-between gap-2 rounded-2xl border border-brand-200/80 bg-white/85 px-3.5 py-3 text-left transition-all hover:border-brand-400 hover:bg-white active:scale-[0.98] dark:border-brand-500/[0.125] dark:bg-white/10"
                      >
                        <span className="truncate text-sm font-semibold text-foreground">{catName}</span>
                        <span
                          className={cn(
                            "shrink-0 rounded-full px-2 py-0.5 text-[11px] font-bold tabular-nums",
                            count > 0
                              ? "bg-brand-600 text-white"
                              : "bg-brand-100 text-brand-700 dark:bg-brand-500/20 dark:text-brand-200",
                          )}
                        >
                          {bnNumber(count)}
                        </span>
                      </button>
                    );
                  })}

                  {/* Last item: custom item name input with "অন্যান্য" placeholder */}
                  {shopCatalog.length > 0 && (
                    <form
                      onSubmit={(e) => {
                        e.preventDefault();
                        handleAddQuickCustomItem();
                      }}
                      className="flex items-center justify-between gap-1.5 rounded-2xl border border-dashed border-brand-300 bg-white/85 px-3 py-2 focus-within:border-brand-600 focus-within:ring-1 focus-within:ring-brand-600/40 dark:border-brand-500/35 dark:bg-white/10"
                    >
                      <input
                        type="text"
                        value={quickCustomItem}
                        onChange={(e) => setQuickCustomItem(e.target.value)}
                        placeholder="অন্যান্য"
                        aria-label="অন্যান্য পণ্যের নাম"
                        className="w-full min-w-0 bg-transparent text-sm font-semibold text-foreground outline-none placeholder:font-medium placeholder:text-muted-foreground/70"
                      />
                      <button
                        type="submit"
                        disabled={!quickCustomItem.trim()}
                        aria-label="কাস্টম পণ্য যোগ করুন"
                        className="inline-flex h-7 w-7 shrink-0 items-center justify-center rounded-full bg-brand-600 text-sm font-bold text-white transition-all hover:bg-brand-700 active:scale-95 disabled:opacity-35"
                      >
                        +
                      </button>
                    </form>
                  )}
                </div>
              </div>
            ) : null}

            {/* Keep InventoryPanel mounted (hidden when category grid or empty picker is shown) so Add Product modal still works */}
            <div className={cn((isBlankCatalogCategory || showCategoryGrid) && "hidden")}>
              <InventoryPanel
                query={query}
                category={category}
                stockFilter={stockFilter}
                expiryFilter={expiryFilter}
                sort={sort}
                addOpen={addOpen}
                setAddOpen={setAddOpen}
                focusId={focusId}
                editOnFocus={editOnFocus}
                onFocusHandled={handleFocusHandled}
              />
            </div>
          </>
        );
      })()}

      <div className="mt-4 space-y-3">
        <Button
          type="button"
          size="lg"
          onClick={() => setAddOpen(true)}
          className="home-card-appear h-12 w-full gap-2 rounded-2xl bg-gradient-to-r from-brand-700 via-brand-600 to-brand-500 font-bold text-white transition-all hover:from-brand-600 hover:via-brand-500 hover:to-brand-400 active:scale-[0.98]"
        >
          <svg
            xmlns="http://www.w3.org/2000/svg"
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            strokeWidth="2.5"
            strokeLinecap="round"
            strokeLinejoin="round"
            className="h-5 w-5 text-white shrink-0"
            aria-hidden="true"
          >
            <path d="M5 12h14" />
            <path d="M12 5v14" />
          </svg>
          <span className="truncate">{v("পণ্য যোগ করুন")}</span>
        </Button>

        <DropdownMenu>
          <DropdownMenuTrigger asChild>
            <Button
              type="button"
              size="lg"
              variant="outline"
              className="home-card-appear h-12 w-full gap-2 rounded-2xl border border-brand-200 bg-gradient-to-br from-brand-100 to-brand-50 font-semibold text-brand-900 transition-all hover:from-brand-200/70 hover:to-brand-100/70 dark:border-brand-500/[0.125] dark:from-brand-500/15 dark:to-brand-500/5 dark:text-brand-200 active:scale-[0.98]"
            >
              <span aria-hidden="true" className="text-base leading-none select-none">📥</span>
              <span>এক্সপোর্ট (PDF / CSV)</span>
            </Button>
          </DropdownMenuTrigger>
          <DropdownMenuContent align="center" className="w-[calc(100vw-2rem)] max-w-sm sm:w-64">
            <DropdownMenuLabel className={BODY_TEXT}>
              এক্সপোর্ট {filteredForExport.length}টি আইটেম
              {filtersActive && (
                <span className={typography("body-muted", "block font-normal")}>
                  বর্তমান ফিল্টারের ভিত্তিতে
                </span>
              )}
            </DropdownMenuLabel>
            <DropdownMenuSeparator />
            <DropdownMenuItem onClick={() => handleExport("pdf")} className={cn("gap-2", BODY_TEXT)}>
              <span aria-hidden="true" className="text-sm leading-none select-none">📄</span> PDF ডাউনলোড
            </DropdownMenuItem>
            <DropdownMenuItem onClick={() => handleExport("csv")} className={cn("gap-2", BODY_TEXT)}>
              <span aria-hidden="true" className="text-sm leading-none select-none">📊</span> CSV ডাউনলোড
            </DropdownMenuItem>
          </DropdownMenuContent>
        </DropdownMenu>
      </div>
    </AppLayout>
  );
}

/**
 * Vertical radio group used inside the Filters slide-out. Exposes one
 * option per row so users can pick a value with a single tap instead of
 * opening a dropdown.
 */
function FilterRadioGroup({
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
  const groupId = `filter-${title.toLowerCase().replace(/\s+/g, "-")}`;
  return (
    <div className="space-y-3">
      <p className={cn("font-semibold text-foreground", BODY_TEXT)}>{title}</p>
      <RadioGroup value={value} onValueChange={onValueChange} className="flex flex-wrap gap-2">
        {options.map((opt) => {
          const id = `${groupId}-${opt.value}`;
          return (
            <div
              key={opt.value}
              className="inline-flex items-center gap-2 rounded-md border bg-card px-3 py-2 transition-colors hover:bg-accent"
            >
              <RadioGroupItem id={id} value={opt.value} />
              <Label htmlFor={id} className={cn("cursor-pointer font-normal", BODY_TEXT)}>
                {opt.label}
              </Label>
            </div>
          );
        })}
      </RadioGroup>
    </div>
  );
}

