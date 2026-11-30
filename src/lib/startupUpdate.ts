import type { LatestBuild } from "@/lib/appUpdate";

export type StartupDeps = {
  fetchLatest: () => Promise<LatestBuild | null>;
  prepare: (latest: LatestBuild) => Promise<boolean>;
  apply: (latest: LatestBuild) => Promise<void>;
  current: string;
  /** How long to wait for the "is there a newer build?" answer (offline / slow networks give up here). */
  timeoutMs: number;
  /** Once a newer build is known, how long the download may take before the installed build starts instead. */
  downloadTimeoutMs?: number;
  /** Called as soon as a newer build is known (the splash then says it is downloading). */
  onNewer?: (latest: LatestBuild) => void;
};

/**
 * Looks for a newer build, downloads it and switches to it, all before the first screen is shown.
 * Whatever happens (offline, slow network, a failed download) it gives up after the time limits and lets
 * the installed build start, so it can never keep the app from opening: `timeoutMs` for the answer, and
 * once a newer build is known `downloadTimeoutMs` for getting it. When the switch succeeds the page
 * reloads on the new build and this never returns. Resolves to true when it applied a build.
 */
export function runStartupUpdate(d: StartupDeps): Promise<boolean> {
  return new Promise<boolean>((resolve) => {
    let done = false;
    let timer: ReturnType<typeof setTimeout> | undefined;
    const finish = (v: boolean) => {
      if (done) return;
      done = true;
      if (timer) clearTimeout(timer);
      resolve(v);
    };
    timer = setTimeout(() => finish(false), d.timeoutMs);
    void (async () => {
      const latest = await d.fetchLatest();
      if (!latest || latest.version === d.current) return false;
      // A newer build exists: allow time to download it.
      if (timer) clearTimeout(timer);
      timer = setTimeout(() => finish(false), d.downloadTimeoutMs ?? d.timeoutMs);
      d.onNewer?.(latest);
      if (!(await d.prepare(latest))) return false;
      await d.apply(latest);
      return true;
    })().then(finish, () => finish(false));
  });
}
