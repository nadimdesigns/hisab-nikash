import { useEffect, useRef } from "react";
import { useLocation, useNavigate } from "react-router-dom";

declare global {
  interface Window {
    /**
     * Called by Android MainActivity's OnBackPressedCallback.
     * Returns "handled" when the web app closed a dialog or navigated back,
     * or "exit" when already on a root screen so Android can leave the app.
     */
    __hisabHandleBack?: () => "handled" | "exit";
  }
}

const ROOT_PATHS = new Set(["/", "/login", "/signin"]);

/**
 * Bridges Android's hardware/gesture back button to real in-app navigation:
 * 1) closes any open modal/dialog/sheet first,
 * 2) navigates back in React Router history (or falls back to "/" from sub-pages),
 * 3) lets Android exit/minimize only when already on a root screen.
 */
export function AndroidBackHandler() {
  const navigate = useNavigate();
  const location = useLocation();
  const pathRef = useRef(location.pathname);
  pathRef.current = location.pathname;

  useEffect(() => {
    window.__hisabHandleBack = () => {
      // 1. Close any open Radix dialog / sheet / quick-search first.
      const openDialog = document.querySelector(
        '[role="dialog"][data-state="open"], [role="alertdialog"][data-state="open"]',
      );
      if (openDialog) {
        document.dispatchEvent(new KeyboardEvent("keydown", { key: "Escape", bubbles: true, cancelable: true }));
        return "handled";
      }

      // 2. On root screens, let Android handle exiting/minimizing the app.
      if (ROOT_PATHS.has(pathRef.current)) {
        return "exit";
      }

      // 3. Navigate back in React Router history, or fall back to Home if there is no prior entry.
      const historyIdx = (window.history.state as { idx?: number } | null)?.idx ?? 0;
      if (historyIdx > 0) {
        navigate(-1);
      } else {
        navigate("/", { replace: true });
      }
      return "handled";
    };

    return () => {
      delete window.__hisabHandleBack;
    };
  }, [navigate]);

  return null;
}
