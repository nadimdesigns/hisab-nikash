import { useMemo, useState } from "react";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import {
  Dialog,
  DialogContent,
  DialogHeader,
  DialogTitle,
  DialogTrigger,
} from "@/components/ui/dialog";
import { cn } from "@/lib/utils";
import { currency } from "@/lib/format";
import { useShop, type Product } from "@/store/shop";
import { typography } from "@/lib/typography";
import { useBusinessProfile } from "@/lib/businessProfile";

type Props = {
  products: Product[];
  value: string;
  onChange: (id: string) => void;
  placeholder?: string;
  /** When true, items with stock===0 are not selectable. */
  disableOutOfStock?: boolean;
  /** When true, shows price + stock info beside the name. */
  showSaleInfo?: boolean;
  className?: string;
};

export function ProductPickerSheet({
  products,
  value,
  onChange,
  placeholder = "Select Product...",
  disableOutOfStock = false,
  showSaleInfo = false,
  className,
}: Props) {
  const { p: profile, v } = useBusinessProfile();
  const [open, setOpen] = useState(false);
  const [query, setQuery] = useState("");
  const [customName, setCustomName] = useState("");

  const selected = products.find((m) => m.id === value);

  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    if (!q) return products;
    return products.filter((m) => m.name.toLowerCase().includes(q));
  }, [products, query]);

  const handleOpenChange = (next: boolean) => {
    setOpen(next);
    if (!next) {
      setQuery("");
      setCustomName("");
    }
  };

  const handlePick = (id: string) => {
    onChange(id);
    setOpen(false);
    setQuery("");
    setCustomName("");
  };

  const handleAddCustom = () => {
    const trimmed = customName.trim();
    if (!trimmed) return;

    const lower = trimmed.toLowerCase();
    const existing = products.find((m) => m.name.trim().toLowerCase() === lower);
    if (existing) {
      const disabled = profile.tracksStock && disableOutOfStock && existing.stock === 0;
      if (!disabled) {
        handlePick(existing.id);
        return;
      }
    }

    const d = new Date();
    d.setMonth(d.getMonth() + 10);
    const expiry = d.toISOString().slice(0, 10);
    const sku = `CUS-${Date.now().toString(36).slice(-4).toUpperCase()}`;

    const prevCount = useShop.getState().products.length;
    useShop.getState().addProduct({
      name: trimmed,
      sku,
      category: "অন্যান্য",
      unit: "piece",
      batch: "",
      expiry,
      stock: 100,
      reorderLevel: 5,
      costPrice: 0,
      sellPrice: 0,
    });

    const latest = useShop.getState().products;
    const created = latest.length > prevCount ? latest[0] : undefined;
    if (created) {
      handlePick(created.id);
    }
  };

  const customInputForm = (
    <form
      onSubmit={(e) => {
        e.preventDefault();
        handleAddCustom();
      }}
      className="mt-1.5 flex items-center justify-between gap-2 rounded-xl border border-dashed border-brand-300 bg-brand-50/40 px-3 py-2 focus-within:border-brand-600 focus-within:ring-1 focus-within:ring-brand-600/40 dark:border-brand-500/35 dark:bg-white/10"
    >
      <input
        type="text"
        value={customName}
        onChange={(e) => setCustomName(e.target.value)}
        placeholder="অন্যান্য"
        aria-label="অন্যান্য পণ্যের নাম"
        className="w-full min-w-0 bg-transparent text-sm font-medium text-foreground outline-none placeholder:font-normal placeholder:text-muted-foreground/75"
      />
      <button
        type="submit"
        disabled={!customName.trim()}
        aria-label="কাস্টম পণ্য যোগ করুন"
        className="inline-flex h-7 w-7 shrink-0 items-center justify-center rounded-full bg-brand-600 text-sm font-bold text-white transition-all hover:bg-brand-700 active:scale-95 disabled:opacity-35"
      >
        +
      </button>
    </form>
  );

  return (
    <Dialog open={open} onOpenChange={handleOpenChange}>
      <DialogTrigger asChild>
        <Button
          type="button"
          variant="outline"
          className={cn(
            "h-12 w-full justify-between px-3 py-2 text-foreground md:h-10",
            "text-[15px] leading-[22px] md:text-base md:leading-6 font-normal capitalize",
            !selected && "text-[#bbbbbb] dark:text-white",
            className,
          )}
        >
          <span className="truncate">
            {selected ? selected.name : placeholder}
          </span>
          <span aria-hidden="true" className="shrink-0 text-xs leading-none text-[#bbbbbb] select-none">▾</span>
        </Button>
      </DialogTrigger>
      <DialogContent
        className="flex max-h-[80svh] w-[calc(100%-2rem)] flex-col overflow-hidden rounded-3xl p-0 sm:max-w-md"
        onOpenAutoFocus={(e) => e.preventDefault()}
      >
        <DialogHeader className="px-6 pt-6 text-left">
          <DialogTitle>Select Product</DialogTitle>
        </DialogHeader>

        <div className="px-6 pt-2">
          <div className="relative">
            <span aria-hidden="true" className="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 text-sm leading-none select-none">🔍</span>
            <Input
              value={query}
              onChange={(e) => setQuery(e.target.value)}
              placeholder="Search products..."
              className="pl-9"
            />
          </div>
        </div>

        <div className="-mt-1 flex-1 overflow-y-auto px-3 pb-6">
          {filtered.length === 0 ? (
            <div className="space-y-2 px-1">
              <p className={typography("body-muted", "py-4 text-center")}>
                {v("কোনো পণ্য পাওয়া যায়নি।")}
              </p>
              {customInputForm}
            </div>
          ) : (
            <ul className="space-y-1">
              {filtered.map((m) => {
                const disabled = profile.tracksStock && disableOutOfStock && m.stock === 0;
                const isSelected = m.id === value;
                return (
                  <li key={m.id}>
                    <button
                      type="button"
                      disabled={disabled}
                      onClick={() => handlePick(m.id)}
                      className={cn(
                        "flex w-full items-center justify-between gap-3 rounded-md px-3 py-2.5 text-left transition-colors hover:bg-accent",
                        isSelected && "bg-accent",
                        disabled && "cursor-not-allowed opacity-50 hover:bg-transparent",
                      )}
                    >
                      <span className="min-w-0 flex-1 truncate font-medium">
                        {m.name}
                      </span>
                      {showSaleInfo && (
                        <span className={typography("body-muted", "shrink-0 tabular-nums")}>
                          {currency(m.sellPrice)}{profile.tracksStock ? ` · ${m.stock} left` : ""}
                        </span>
                      )}
                    </button>
                  </li>
                );
              })}
              <li className="px-1 pt-1">{customInputForm}</li>
            </ul>
          )}
        </div>
      </DialogContent>
    </Dialog>
  );
}

export default ProductPickerSheet;
