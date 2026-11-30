import { useEffect, useMemo, useState } from "react";
import { useShop } from "@/store/shop";
import { loadProfiles, PROFILES_KEY } from "@/lib/customerProfiles";

/**
 * Names of the people the account already knows (from past entries and saved profiles), sorted: the source
 * for the "who" dropdown of a due entry. Refreshes when profiles change in another tab or the app regains focus.
 */
export function useCustomerNames(): string[] {
  const sales = useShop((s) => s.sales);
  const [profileNames, setProfileNames] = useState<string[]>(() => Object.keys(loadProfiles()));

  useEffect(() => {
    const refresh = () => setProfileNames(Object.keys(loadProfiles()));
    const onStorage = (e: StorageEvent) => {
      if (e.key === PROFILES_KEY) refresh();
    };
    window.addEventListener("storage", onStorage);
    window.addEventListener("focus", refresh);
    return () => {
      window.removeEventListener("storage", onStorage);
      window.removeEventListener("focus", refresh);
    };
  }, []);

  return useMemo(() => {
    const set = new Set<string>();
    for (const s of sales) {
      const n = (s.customer || "").trim();
      if (n && n.toLowerCase() !== "unknown") set.add(n);
    }
    for (const n of profileNames) {
      const t = n.trim();
      if (t && t.toLowerCase() !== "unknown") set.add(t);
    }
    return Array.from(set).sort((a, b) => a.localeCompare(b, undefined, { sensitivity: "base" }));
  }, [sales, profileNames]);
}
