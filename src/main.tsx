import { createRoot } from "react-dom/client";
import App from "./App.tsx";
import { updateBeforeStart } from "./lib/appUpdate";

// Fonts are self-hosted rather than pulled from Google Fonts: the app must
// render on a dead connection (see the service worker), and a blocking
// stylesheet request in <head> is the one thing that would stop it.
//
// Anek Bangla is the sole app-wide font family across all scripts and weights.
import "@fontsource/anek-bangla/400.css";
import "@fontsource/anek-bangla/500.css";
import "@fontsource/anek-bangla/600.css";
import "@fontsource/anek-bangla/700.css";
import "@fontsource/anek-bangla/800.css";
import "@fontsource/oswald/400.css";

import "./index.css";

const rootEl = document.getElementById("root")!;

/**
 * Android app: before the first screen, look for a newer UI and switch to it (the phone is online, so
 * it opens on the newest build instead of the one inside the APK / the last one it happened to
 * download). Gives up after a few seconds and never blocks an offline start.
 */
async function start() {
  if (__IS_APK__) {
    let started = false;
    let skip: () => void = () => {};
    const skipped = new Promise<void>((resolve) => (skip = resolve));
    const splash = (msg: string, withSkip: boolean) => {
      if (started) return;
      rootEl.innerHTML =
        '<div style="min-height:100svh;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:12px;background:#02102a;color:#fff;font-family:sans-serif">' +
        '<div style="font-size:22px;font-weight:700">হিসাব নিকাশ</div>' +
        `<div style="font-size:13px;opacity:.75">${msg}</div>` +
        (withSkip ? '<button id="skip-update" style="margin-top:8px;padding:8px 16px;border-radius:999px;border:1px solid rgba(255,255,255,.35);background:transparent;color:#fff;font-size:13px">এড়িয়ে যান</button>' : "") +
        "</div>";
      document.getElementById("skip-update")?.addEventListener("click", () => skip());
    };
    // Only show something if the check takes noticeable time; an offline / up-to-date start has no flash.
    const t1 = window.setTimeout(() => splash("নতুন সংস্করণ দেখা হচ্ছে…", false), 400);
    let t2 = 0;
    try {
      // Confirms this bundle started (the updater rolls a bundle back if it never does).
      void import("@/targets/apk/otaUpdate").then((ota) => ota.markReady());
      await Promise.race([
        updateBeforeStart(() => {
          // A newer build exists: say it is coming, and offer to carry on without it after a while.
          splash("নতুন সংস্করণ নামছে…", false);
          t2 = window.setTimeout(() => splash("নতুন সংস্করণ নামছে…", true), 6000);
        }),
        skipped,
      ]);
    } catch {
      /* start the installed build */
    }
    started = true;
    window.clearTimeout(t1);
    window.clearTimeout(t2);
  }
  createRoot(rootEl).render(<App />);
}

void start();
