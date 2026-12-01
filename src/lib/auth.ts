import { useEffect, useState } from "react";
import type { Session, User } from "@supabase/supabase-js";
import { supabase } from "@/integrations/supabase/client";
import { isDemoMode, disableDemoMode, DEMO_EMAIL, setCachedRole } from "@/lib/demoMode";

/**
 * A minimal in-memory "session" used for the client-side demo account.
 * It is NOT a real Supabase session — it only satisfies the auth guard so
 * the demo user can browse the app while writing to namespaced storage.
 */
function buildDemoSession(): { session: Session; user: User } {
  const user = {
    id: "demo-user",
    email: DEMO_EMAIL,
    user_metadata: { full_name: "Demo User", name: "Demo User" },
    app_metadata: { provider: "demo" },
    aud: "authenticated",
    created_at: new Date(0).toISOString(),
  } as unknown as User;
  const session = {
    access_token: "demo",
    refresh_token: "demo",
    expires_in: 3600,
    expires_at: Math.floor(Date.now() / 1000) + 3600,
    token_type: "bearer",
    user,
  } as unknown as Session;
  return { session, user };
}

/**
 * Last known session, shared across hook instances. Every route mounts its own
 * `RequireAuth`, so without this each page navigation would restart in the
 * "loading" state and flash a spinner while the session is re-read.
 * `undefined` = not resolved yet, `null` = resolved as signed out.
 */
let cachedSession: Session | null | undefined;

/**
 * Staying signed in. The shop's data lives on this device, so the only thing that may end a
 * session is the user pressing "sign out". supabase-js drops its session whenever a token
 * refresh fails (offline, flaky network, server-side revoke, a rotated refresh token), which
 * used to throw people back to onboarding. We therefore keep our own copy of the last good
 * session (DEVICE_SESSION_KEY) and fall back to it whenever supabase-js reports "no session".
 * Only `signOut()` removes it.
 */
const DEVICE_SESSION_KEY = "hisab-nikash-device-session";

function supabaseTokenKey(): string | null {
  try {
    return `sb-${new URL(import.meta.env.VITE_SUPABASE_URL).hostname.split(".")[0]}-auth-token`;
  } catch {
    return null;
  }
}

/**
 * A session only works on the Supabase project that issued it. After the app moved to another project
 * (see CLAUDE.md), sessions kept from the old one would look signed in but every request would fail, so
 * they are dropped and the user signs in again (same phone + PIN, same account id, same shop data).
 * Unreadable tokens are kept: a parsing problem must never sign anybody out.
 */
function issuedByThisProject(s: Session): boolean {
  try {
    const origin = new URL(import.meta.env.VITE_SUPABASE_URL).origin;
    const part = s.access_token.split(".")[1];
    if (!part) return true;
    const payload = JSON.parse(atob(part.replace(/-/g, "+").replace(/_/g, "/")));
    return typeof payload?.iss !== "string" || payload.iss.startsWith(origin);
  } catch {
    return true;
  }
}

function readSession(key: string | null): Session | null {
  try {
    const raw = key ? localStorage.getItem(key) : null;
    const stored = raw ? JSON.parse(raw) : null;
    if (!(stored?.user && stored?.refresh_token)) return null;
    if (!issuedByThisProject(stored as Session)) {
      if (key === DEVICE_SESSION_KEY) localStorage.removeItem(key); // never trust it again
      return null;
    }
    return stored as Session;
  } catch {
    return null;
  }
}

function rememberSession(s: Session | null): void {
  if (!s || s.access_token === "demo") return;
  try {
    localStorage.setItem(DEVICE_SESSION_KEY, JSON.stringify(s));
  } catch {
    /* storage full/unavailable: supabase-js' own copy still applies */
  }
}

/** True once the user explicitly signed out in this page load (until they sign in again). */
let signedOutByUser = false;

/** supabase's session, else our remembered one (also adopts an existing supabase token on first run). */
const keepSignedIn = (s: Session | null): Session | null => {
  if (s) {
    signedOutByUser = false;
    try {
      sessionStorage.removeItem(SKIP_ONBOARDING_KEY);
    } catch {
      /* ignore */
    }
    rememberSession(s);
    return s;
  }
  if (signedOutByUser) return null;
  return readSession(DEVICE_SESSION_KEY) ?? readSession(supabaseTokenKey());
};

type AuthSnapshot = { session: Session | null; user: User | null; loading: boolean };

const authListeners = new Set<() => void>();
let authInitialized = false;
let authSnapshot: AuthSnapshot = isDemoMode()
  ? { ...buildDemoSession(), loading: false }
  : { session: null, user: null, loading: true };

function notifyAuth(next: AuthSnapshot): void {
  if (
    authSnapshot.session === next.session &&
    authSnapshot.user === next.user &&
    authSnapshot.loading === next.loading
  ) {
    return;
  }
  authSnapshot = next;
  authListeners.forEach((fn) => fn());
}

function ensureAuthInitialized(): void {
  if (authInitialized) return;
  authInitialized = true;

  const syncDemo = () => {
    if (isDemoMode()) {
      const { session, user } = buildDemoSession();
      notifyAuth({ session, user, loading: false });
    } else {
      notifyAuth({
        session: cachedSession ?? null,
        user: cachedSession?.user ?? null,
        loading: cachedSession === undefined,
      });
    }
  };

  window.addEventListener("storage", syncDemo);
  window.addEventListener("pharmasee-demo-changed", syncDemo);

  // Timeout safeguard: if Supabase takes more than 1.2s to reply or is offline, unblock loading
  const timeoutTimer = window.setTimeout(() => {
    if (isDemoMode() || cachedSession !== undefined) return;
    const grace = keepSignedIn(null);
    cachedSession = grace;
    notifyAuth({ session: grace, user: grace?.user ?? null, loading: false });
  }, 1200);

  supabase.auth.onAuthStateChange((_event, raw) => {
    const s = keepSignedIn(raw);
    // Cache first: a sign-in event can arrive just after the screen that started it unmounted,
    // and the next screen (RequireAuth) must still see the new session.
    cachedSession = s;
    window.clearTimeout(timeoutTimer);
    if (!isDemoMode()) notifyAuth({ session: s, user: s?.user ?? null, loading: false });
  });

  supabase.auth.getSession()
    .then(({ data: { session: raw } }) => {
      const s = keepSignedIn(raw);
      cachedSession = s;
      window.clearTimeout(timeoutTimer);
      if (!isDemoMode()) notifyAuth({ session: s, user: s?.user ?? null, loading: false });
    })
    .catch(() => {
      window.clearTimeout(timeoutTimer);
      if (!isDemoMode()) notifyAuth({ session: cachedSession ?? null, user: cachedSession?.user ?? null, loading: false });
    });
}

/**
 * React hook returning the current Supabase session and user.
 * Uses a single shared listener so route transitions never re-run getSession().
 * When demo mode is active, returns a synthetic demo session instead of
 * touching Supabase auth.
 */
export function useAuth() {
  const [snap, setSnap] = useState<AuthSnapshot>(() => {
    if (isDemoMode()) return { ...buildDemoSession(), loading: false };
    return authSnapshot;
  });

  useEffect(() => {
    ensureAuthInitialized();
    const onChange = () => setSnap(authSnapshot);
    authListeners.add(onChange);
    // Sync immediately in case ensureAuthInitialized updated state synchronously.
    onChange();
    return () => {
      authListeners.delete(onChange);
    };
  }, []);

  return snap;
}

/**
 * Set on sign-out so the login screen opens straight on the phone step instead
 * of replaying the shop-type onboarding. sessionStorage (not router state) so it
 * also survives the page reload that demo-mode sign-out triggers.
 */
export const SKIP_ONBOARDING_KEY = "hisab-nikash-skip-onboarding";

export async function signOut(): Promise<void> {
  try {
    sessionStorage.setItem(SKIP_ONBOARDING_KEY, "1");
  } catch {
    /* storage unavailable: fall back to the normal onboarding */
  }
  setCachedRole(null);
  cachedSession = null;
  signedOutByUser = true;
  notifyAuth({ session: null, user: null, loading: false });
  try {
    localStorage.removeItem(DEVICE_SESSION_KEY);
  } catch {
    /* ignore */
  }
  if (isDemoMode()) {
    disableDemoMode();
    window.dispatchEvent(new Event("pharmasee-demo-changed"));
    // Reload so all persisted stores re-init with non-demo keys.
    window.location.reload();
    return;
  }
  try {
    await supabase.auth.signOut();
  } catch {
    /* offline: still sign out on this device */
  }
  try {
    const key = supabaseTokenKey();
    if (key) localStorage.removeItem(key);
  } catch {
    /* ignore */
  }
}
