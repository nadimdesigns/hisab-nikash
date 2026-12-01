import { NavLink as RouterNavLink, useLocation } from "react-router-dom";
import { BrandLogo } from "@/components/BrandLogo";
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

export function AppSidebar() {
  const { state } = useSidebar();
  const { p, v } = useBusinessProfile();
  const items = [
    { title: p.nav.home, url: "/", emoji: p.icons.home, end: true },
    { title: p.nav.items, url: "/stocks", emoji: p.icons.items },
    { title: p.nav.people, url: "/customers", emoji: p.icons.people },
    { title: v(NAV.purchases), url: "/accounting?tab=purchase", emoji: p.icons.purchases },
    { title: NAV.expenses, url: "/accounting?tab=payment", emoji: p.icons.expenses },
    { title: p.nav.accounting, url: "/accounting", emoji: p.icons.accounting },
  ];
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
                const active = item.end
                  ? location.pathname === item.url
                  : location.pathname.startsWith(item.url);
                return (
                  <SidebarMenuItem key={item.title}>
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
                        <span aria-hidden="true" className="text-lg leading-none select-none">
                          {item.emoji}
                        </span>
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
