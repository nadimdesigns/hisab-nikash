import { supabase } from "@/integrations/supabase/client";
import { isDemoMode } from "@/lib/demoMode";
import { scopedKey } from "@/lib/accountScope";

/**
 * The account's type (what it is for: shop, salon, samity, school...) is chosen once, at signup, and then
 * belongs to the account for good: it is stored with the account on the server (`user_metadata.shop_type`)
 * and every device that signs in to it shows that type. A new onboarding on a phone never changes an
 * existing account (the onboarding choice is only used when the account is created), and a device that
 * only has a local copy hands it to the server once, when the server has none yet.
 */

export const SHOP_TYPE_KEY = "hisab-nikash-shop-type";

const VALID = new Set(["grocery", "pharmacy", "tea_stall", "raw_market", "other", "salon", "samity", "personal", "education", "service"]);
export const isShopTypeId = (v: unknown): v is string => typeof v === "string" && VALID.has(v);

const readLocal = (): string | null => {
  try {
    return localStorage.getItem(scopedKey(SHOP_TYPE_KEY));
  } catch {
    return null;
  }
};

function writeLocal(type: string): void {
  const key = scopedKey(SHOP_TYPE_KEY);
  try {
    if (localStorage.getItem(key) === type) return;
    localStorage.setItem(key, type);
    // Screens that show the type (nav, titles) listen for this, like for another tab's write.
    window.dispatchEvent(new StorageEvent("storage", { key, newValue: type, storageArea: localStorage }));
  } catch {
    /* storage unavailable */
  }
}

/** Stores the type with the account (signup). Failures are fine: `settleAccountType` retries from the local copy. */
export async function saveAccountType(type: string): Promise<void> {
  if (!isShopTypeId(type)) return;
  try {
    await supabase.auth.updateUser({ data: { shop_type: type } });
  } catch {
    /* offline: settled later */
  }
}

const settled = new Set<string>();

/**
 * Makes this device agree with the account. The server's value always wins; only when the server has
 * none (accounts made before this existed) is the local copy stored there, once. Runs once per signed-in
 * account per page load and never throws.
 */
export async function settleAccountType(userId: string): Promise<void> {
  if (isDemoMode() || settled.has(userId)) return;
  try {
    // getUser asks the server, so a stale session on this phone cannot hide a type chosen elsewhere.
    const { data, error } = await supabase.auth.getUser();
    if (error || !data.user || data.user.id !== userId) return; // offline / signed out: try again next time
    settled.add(userId);
    const serverType = (data.user.user_metadata as { shop_type?: unknown } | undefined)?.shop_type;
    if (isShopTypeId(serverType)) {
      writeLocal(serverType);
      return;
    }
    const local = readLocal();
    if (isShopTypeId(local)) await saveAccountType(local);
  } catch {
    /* keep what the device has */
  }
}
