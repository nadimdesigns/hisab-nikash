/**
 * Shared dynamic-import loaders for authenticated app routes.
 *
 * Keeping the loaders in one module lets both `React.lazy(...)` and background
 * prefetching share the exact same Vite chunk promises, so navigating between
 * bottom-nav tabs never waits on a cold network fetch or flashes a blank spinner.
 */
export const routeLoaders = {
  index: () => import("@/pages/Index.tsx"),
  stocks: () => import("@/pages/Inventory.tsx"),
  newSale: () => import("@/pages/NewSale.tsx"),
  customers: () => import("@/pages/Customers.tsx"),
  customerDetails: () => import("@/pages/CustomerDetails.tsx"),
  accounting: () => import("@/pages/Accounting.tsx"),
  account: () => import("@/pages/Account.tsx"),
} as const;

type LoaderKey = keyof typeof routeLoaders;

const prefetched = new Set<LoaderKey>();

function warm(key: LoaderKey): void {
  if (prefetched.has(key)) return;
  prefetched.add(key);
  void routeLoaders[key]().catch(() => {
    // Allow retry if the network was briefly offline during prefetch.
    prefetched.delete(key);
  });
}

/** Prefetches the chunk for a given in-app URL (e.g. on nav pointerdown / hover). */
export function prefetchRoute(url: string): void {
  const path = url.split("?")[0];
  if (path === "/") return warm("index");
  if (path.startsWith("/stocks")) return warm("stocks");
  if (path.startsWith("/new-sale")) return warm("newSale");
  if (path.startsWith("/customers/")) return warm("customerDetails");
  if (path.startsWith("/customers")) return warm("customers");
  if (path.startsWith("/accounting")) return warm("accounting");
  if (path.startsWith("/account")) return warm("account");
}

let corePrefetched = false;

/**
 * Warms all primary tab chunks in the background once the browser is idle
 * after sign-in, making tab switches instant without bloating the /login load.
 */
export function prefetchCoreRoutes(): void {
  if (corePrefetched || typeof window === "undefined") return;
  corePrefetched = true;
  const run = () => {
    warm("index");
    warm("newSale");
    warm("accounting");
    warm("customers");
    warm("stocks");
    warm("account");
  };
  const ric = (window as unknown as { requestIdleCallback?: (cb: () => void, opts?: { timeout: number }) => number })
    .requestIdleCallback;
  if (typeof ric === "function") {
    ric(run, { timeout: 1200 });
  } else {
    window.setTimeout(run, 300);
  }
}
