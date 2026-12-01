import { Navigate, Outlet, useLocation } from "react-router-dom";
import { SKIP_ONBOARDING_KEY, useAuth } from "@/lib/auth";
import { useUserRole } from "@/lib/useIsAdmin";
import { isDemoMode } from "@/lib/demoMode";
import { useEffect } from "react";
import { activateAccount, getActiveAccount } from "@/lib/accountScope";
import { settleAccountType } from "@/lib/accountType";
import { prefetchCoreRoutes } from "@/lib/routePrefetch";

const signedOutRedirect = (): "/signin" | "/login" => {
  try {
    return sessionStorage.getItem(SKIP_ONBOARDING_KEY) ? "/signin" : "/login";
  } catch {
    return "/login";
  }
};

export default function RequireAuth({ children }: { children?: JSX.Element }) {
  const location = useLocation();
  const { session, loading } = useAuth();
  // Side-effect only: caches the user's role to localStorage so the synchronous
  // `isReadOnly()` guard used by stores can react to demo-role users.
  useUserRole();

  // Stores read their (per-account) storage keys when the page loads. If the signed-in account is
  // not the one the stores were loaded for (first launch after this update, or a different
  // account on this phone), switch to its own data and reload once.
  const accountMismatch = !loading && !!session && !isDemoMode() && getActiveAccount() !== session.user.id;
  if (accountMismatch && session) {
    activateAccount(session.user.id, { isNew: false });
    if (getActiveAccount() === session.user.id) window.location.reload(); // (no reload loop if storage is unavailable)
  }

  // The account's type lives on the server: show it here, whatever this phone had or onboarding picked.
  const userId = session?.user.id;
  useEffect(() => {
    if (userId && !accountMismatch && !isDemoMode()) void settleAccountType(userId);
  }, [userId, accountMismatch]);

  // Warm the main tab chunks in the background once signed in so tab switches are instant.
  useEffect(() => {
    if (!loading && session && !accountMismatch) prefetchCoreRoutes();
  }, [loading, session, accountMismatch]);

  if (loading || accountMismatch) {
    return (
      <div className="flex h-[100svh] items-center justify-center bg-background">
        <div className="h-8 w-8 animate-spin rounded-full border-2 border-primary border-t-transparent" />
      </div>
    );
  }

  if (!session) {
    return <Navigate to={signedOutRedirect()} state={{ from: location }} replace />;
  }
  return children ?? <Outlet />;
}
