import type { BusinessProfile } from "@/lib/businessProfile";

export type PrimaryNavItem = {
  id: "home" | "items" | "sale" | "accounting" | "people";
  title: string;
  url: string;
  /** Emoji icon; undefined for retail's center sale button (which uses the ৳ mark). */
  emoji?: string;
  /** Render the golden ৳ TakaCoinIcon instead of an emoji (personal / family সঞ্চয় tab). */
  coin?: boolean;
  /** Match pathname strictly (used for "/"). */
  end?: boolean;
};

/**
 * Single source of truth for the 5 primary navigation items shared by
 * MobileBottomNav (mobile) and AppSidebar (desktop), as well as /style-guide.
 *
 * Keeping both menus backed by this list guarantees desktop's 5 left-sidebar
 * items always stay synced with mobile's 5 bottom-nav items in order, label,
 * icon, URL, and active state.
 */
export function getPrimaryNavItems(profile: BusinessProfile): PrimaryNavItem[] {
  const isPersonal = profile.key === "personal";
  return [
    { id: "home", title: profile.nav.home, url: "/", emoji: profile.icons.home, end: true },
    isPersonal
      ? { id: "items", title: profile.purchaseExpense, url: "/new-sale?mode=credit", emoji: profile.icons.expenses }
      : { id: "items", title: profile.nav.items, url: "/stocks", emoji: profile.icons.items },
    { id: "sale", title: profile.nav.sale, url: "/new-sale", emoji: profile.icons.sale },
    { id: "accounting", title: profile.nav.accounting, url: "/accounting", emoji: profile.icons.accounting },
    { id: "people", title: profile.nav.people, url: "/customers", emoji: profile.icons.people, coin: isPersonal },
  ];
}

export function isPrimaryNavActive(
  item: PrimaryNavItem,
  pathname: string,
  search: string,
  profile: BusinessProfile,
): boolean {
  const isPersonal = profile.key === "personal";
  const isCreditMode = new URLSearchParams(search).get("mode") === "credit";
  const isPersonalExpense = isPersonal && pathname.startsWith("/new-sale") && isCreditMode;

  if (item.url === "/new-sale?mode=credit") return isPersonalExpense;
  if (item.id === "sale") return pathname.startsWith("/new-sale") && !isPersonalExpense;
  return item.end ? pathname === item.url : pathname.startsWith(item.url);
}
