import { ReactNode } from "react";
import { Link } from "react-router-dom";
import { SidebarProvider, SidebarTrigger } from "@/components/ui/sidebar";
import { AppSidebar } from "./AppSidebar";
import { MobileBottomNav } from "./MobileBottomNav";
import { LiveClock } from "./LiveClock";
import { Button } from "@/components/ui/button";
import { Avatar, AvatarFallback } from "@/components/ui/avatar";
import { Tooltip, TooltipContent, TooltipTrigger } from "@/components/ui/tooltip";
import { openProductQuickSearch } from "@/lib/quickSearchEvents";
import { typography } from "@/lib/typography";
import { useAuth } from "@/lib/auth";
import { prefetchRoute } from "@/lib/routePrefetch";

export default function AppLayout({ children, title }: { children: ReactNode; title: string }) {
  const { user } = useAuth();

  const initialsSource =
    (user?.user_metadata?.full_name as string | undefined) ||
    (user?.user_metadata?.name as string | undefined) ||
    user?.email ||
    "U";
  const initials = initialsSource.slice(0, 2).toUpperCase();
  return (
    <SidebarProvider>
      <div className="flex min-h-screen w-full bg-background">
        <div className="hidden md:block">
          <AppSidebar />
        </div>
        <div className="flex min-w-0 flex-1 flex-col">
          <header
            className="sticky top-0 z-30 border-b border-brand-700/40 text-sidebar-foreground backdrop-blur-2xl"
            style={{
              // The bar's background runs under the status bar / notch (edge-to-edge); its content sits below it.
              paddingTop: "env(safe-area-inset-top)",
              background: "linear-gradient(180deg, rgba(6, 28, 66, 0.84) 0%, rgba(2, 12, 34, 0.9) 100%)",
              backdropFilter: "blur(20px)",
              WebkitBackdropFilter: "blur(20px)",
            }}
          >
            <div className="relative flex h-14 items-center gap-3 px-4 pt-[5px] md:pt-0">
              <div className="hidden md:block">
                <SidebarTrigger />
              </div>
              <h1 className={typography("h3", "whitespace-nowrap shrink-0 text-sidebar-foreground")}>{title}</h1>

              {/* Live Digital Clock centered */}
              <div className="pointer-events-none absolute left-1/2 top-1/2 -translate-x-1/2 -translate-y-1/2 flex items-center justify-center">
                <LiveClock
                  pattern="hh:mm:ss a"
                  className="text-[16px] font-normal leading-none tracking-wide text-white tabular-nums select-none"
                  style={{ fontFamily: "'Oswald', sans-serif" }}
                />
              </div>
              <div className="ml-auto flex items-center gap-1">
                <Button
                  variant="ghost"
                  size="icon"
                  onClick={openProductQuickSearch}
                  aria-label="Search products"
                  title="Search products (⌘K)"
                >
                  <span aria-hidden="true" className="text-base leading-none select-none">🔍</span>
                </Button>
                <Tooltip>
                  <TooltipTrigger asChild>
                    <Button asChild variant="ghost" size="icon" aria-label="Open account">
                      <Link
                        to="/account"
                        onPointerDown={() => prefetchRoute("/account")}
                        onMouseEnter={() => prefetchRoute("/account")}
                      >
                        <Avatar className="h-7 w-7">
                          <AvatarFallback className="bg-primary text-primary-foreground text-xs font-semibold">
                            {initials}
                          </AvatarFallback>
                        </Avatar>
                      </Link>
                    </Button>
                  </TooltipTrigger>
                  <TooltipContent side="bottom">Account</TooltipContent>
                </Tooltip>
              </div>
            </div>
          </header>
          <main className="min-w-0 flex-1 p-4 pb-[calc(6rem+30px+env(safe-area-inset-bottom))] md:p-6 md:pb-6">
            <div className="mx-auto w-full min-w-0 md:w-[95%] min-[1700px]:w-3/4">{children}</div>
          </main>
        </div>
        <MobileBottomNav />
      </div>
    </SidebarProvider>
  );
}
