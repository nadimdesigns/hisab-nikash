import { NavLink as RouterNavLink, useLocation } from "react-router-dom";
import { BrandLogo } from "@/components/BrandLogo";
import { TakaCoinIcon } from "@/components/TakaCoinIcon";
import { APP_NAME, NAV } from "@/lib/copy";
import { useBusinessProfile } from "@/lib/businessProfile";
import {
  Sidebar,
  SidebarContent,
  SidebarGroup,
  SidebarGroupContent,
  SidebarGroupLabel,
  SidebarHeader,
  SidebarMenu,
  SidebarMenuButton,
  SidebarMenuItem,
  useSidebar,
} from "@/components/ui/sidebar";
import { typography } from "@/lib/typography";
import { cn } from "@/lib/utils";
import { prefetchRoute } from "@/lib/routePrefetch";
import { getPrimaryNavItems, isPrimaryNavActive } from "@/lib/primaryNav";

export function AppSidebar() {
  const { state } = useSidebar();
  const { p } = useBusinessProfile();
  // Always synced with MobileBottomNav (same 5 items, labels, icons, URLs and active states).
  const items = getPrimaryNavItems(p);
  const collapsed = state === "collapsed";
  const location = useLocation();
  // Force the design-system Body token on every nav row so the sidebar
  // primitive's hardcoded `text-sm` can't downgrade us to a different role.
  const navBodyClass = typography("body");

  return (
    <Sidebar collapsible="icon">
      <SidebarHeader>
        <div className="flex items-center gap-2 px-2 py-3 group-data-[collapsible=icon]:justify-center group-data-[collapsible=icon]:px-0">
          <BrandLogo className="h-9 w-9 shadow-elevated" />
          {!collapsed && (
            <div className="flex flex-col leading-tight">
              <span className={typography("body-strong", "text-sidebar-foreground")}>{APP_NAME}</span>
              <span className={typography("body-muted", "text-sidebar-foreground/60")}>{p.tagline}</span>
            </div>
          )}
        </div>
      </SidebarHeader>
      <SidebarContent>
        <SidebarGroup>
          <SidebarGroupLabel>{NAV.workspace}</SidebarGroupLabel>
          <SidebarGroupContent>
            <SidebarMenu>
              {items.map((item) => {
                const active = isPrimaryNavActive(item, location.pathname, location.search, p);
                return (
                  <SidebarMenuItem key={item.id}>
                    <SidebarMenuButton
                      asChild
                      isActive={active}
                      tooltip={item.title}
                      className={cn("h-12", navBodyClass, "!text-sidebar-foreground", "group-data-[collapsible=icon]:mx-auto")}
                    >
                      <RouterNavLink
                        to={item.url}
                        end={item.end}
                        onPointerDown={() => prefetchRoute(item.url)}
                        onMouseEnter={() => prefetchRoute(item.url)}
                      >
                        {item.coin ? (
                          <TakaCoinIcon size={20} className="shrink-0 select-none" />
                        ) : (
                          <span aria-hidden="true" className="text-lg leading-none select-none">
                            {item.emoji ?? "৳"}
                          </span>
                        )}
                        {!collapsed && (
                          <span className={cn(navBodyClass, "!text-sidebar-foreground")}>{item.title}</span>
                        )}
                      </RouterNavLink>
                    </SidebarMenuButton>
                  </SidebarMenuItem>
                );
              })}
            </SidebarMenu>
          </SidebarGroupContent>
        </SidebarGroup>
      </SidebarContent>
    </Sidebar>
  );
}
