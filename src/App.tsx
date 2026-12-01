import { lazy, Suspense } from "react";
import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { BrowserRouter, Route, Routes, useLocation } from "react-router-dom";
import { Toaster as Sonner } from "@/components/ui/sonner";
import { Toaster } from "@/components/ui/toaster";
import { TooltipProvider } from "@/components/ui/tooltip";
import { ThemeProvider } from "@/components/ThemeProvider";
import RequireAuth from "./components/RequireAuth";
import { ScrollToTop } from "./components/ScrollToTop";
import { AndroidBackHandler } from "./components/AndroidBackHandler";
import { useAppUpdater } from "./lib/appUpdate";
import { useCloudSync } from "./lib/cloudSync";
import { routeLoaders } from "./lib/routePrefetch";

const Index = lazy(routeLoaders.index);
const Inventory = lazy(routeLoaders.stocks);
const NewSale = lazy(routeLoaders.newSale);
const Customers = lazy(routeLoaders.customers);
const CustomerDetails = lazy(routeLoaders.customerDetails);
const Accounting = lazy(routeLoaders.accounting);
const Account = lazy(routeLoaders.account);
const NotFound = lazy(() => import("./pages/NotFound.tsx"));
const Login = lazy(() => import("./pages/Login.tsx"));
const SignIn = lazy(() => import("./pages/SignIn.tsx"));
const Privacy = lazy(() => import("./pages/Privacy.tsx"));
// The style guide is a web-only reference page; the Android bundle leaves it out.
const StyleGuide = __IS_APK__ ? null : lazy(() => import("./pages/StyleGuide.tsx"));
// Quick-search pulls in fuse.js, date-fns and the whole shop store, so it is
// loaded off the critical path and never on the login screen.
const ProductQuickSearch = lazy(() =>
  import("./components/ProductQuickSearch").then((m) => ({ default: m.ProductQuickSearch })),
);

/** Mounts the "reload when a newer build is deployed" watcher inside the router. */
const AppUpdater = () => {
  useAppUpdater();
  return null;
};

/** Keeps this device's shop data and the cloud copy in step (same phone number, any device). */
const CloudSync = () => {
  useCloudSync();
  return null;
};

const GlobalQuickSearch = () => {
  const { pathname } = useLocation();
  if (pathname === "/login" || pathname === "/signin") return null;
  return (
    <Suspense fallback={null}>
      <ProductQuickSearch />
    </Suspense>
  );
};

const PageFallback = () => (
  <div className="flex h-[100svh] items-center justify-center bg-background">
    <div className="h-8 w-8 animate-spin rounded-full border-2 border-primary border-t-transparent" />
  </div>
);

const queryClient = new QueryClient();

const App = () => (
  <QueryClientProvider client={queryClient}>
    <ThemeProvider>
      <TooltipProvider>
        <Toaster />
        <Sonner />
        <BrowserRouter>
          <ScrollToTop />
          <AndroidBackHandler />
          <AppUpdater />
          <CloudSync />
          <GlobalQuickSearch />
          <Suspense fallback={<PageFallback />}>
            <Routes>
              <Route path="/login" element={<Login />} />
              <Route path="/signin" element={<SignIn />} />
              <Route path="/privacy" element={<Privacy />} />
              {StyleGuide && <Route path="/style-guide" element={<StyleGuide />} />}
              <Route element={<RequireAuth />}>
                <Route path="/" element={<Index />} />
                <Route path="/stocks" element={<Inventory />} />
                <Route path="/new-sale" element={<NewSale />} />
                <Route path="/customers" element={<Customers />} />
                <Route path="/customers/:id" element={<CustomerDetails />} />
                <Route path="/accounting" element={<Accounting />} />
                <Route path="/account" element={<Account />} />
              </Route>
              {/* ADD ALL CUSTOM ROUTES ABOVE THE CATCH-ALL "*" ROUTE */}
              <Route path="*" element={<NotFound />} />
            </Routes>
          </Suspense>
        </BrowserRouter>
      </TooltipProvider>
    </ThemeProvider>
  </QueryClientProvider>
);

export default App;
