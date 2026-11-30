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
    // Only show something if the check takes noticeable time; an offline / up-to-date start has no flash.
    window.setTimeout(() => {
      if (started) return;
      rootEl.innerHTML =
        '<div style="min-height:100svh;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:10px;background:#02102a;color:#fff;font-family:sans-serif">' +
        '<div style="font-size:22px;font-weight:700">হিসাব নিকাশ</div>' +
        '<div style="font-size:13px;opacity:.7">নতুন সংস্করণ দেখা হচ্ছে…</div></div>';
    }, 400);
    try {
      // Confirms this bundle started (the updater rolls a bundle back if it never does).
      void import("@/targets/apk/otaUpdate").then((ota) => ota.markReady());
      await updateBeforeStart();
    } catch {
      /* start the installed build */
    }
    started = true;
  }
  createRoot(rootEl).render(<App />);
}

void start();
