import type { LatestBuild } from "@/lib/appUpdate";

export type StartupDeps = {
  fetchLatest: () => Promise<LatestBuild | null>;
  prepare: (latest: LatestBuild) => Promise<boolean>;
  apply: (latest: LatestBuild) => Promise<void>;
  current: string;
  timeoutMs: number;
};

/**
 * Looks for a newer build, downloads it and switches to it, all before the first screen is shown.
 * Whatever happens (offline, slow network, a failed download) it gives up after `timeoutMs` and lets the
 * installed build start, so it can never keep the app from opening. When the switch succeeds the page
 * reloads on the new build and this never returns. Resolves to true when it applied a build.
 */
export async function runStartupUpdate(d: StartupDeps): Promise<boolean> {
  const work = (async () => {
    const latest = await d.fetchLatest();
    if (!latest || latest.version === d.current) return false;
    if (!(await d.prepare(latest))) return false;
    await d.apply(latest);
    return true;
  })().catch(() => false);
  const timeout = new Promise<boolean>((resolve) => setTimeout(() => resolve(false), d.timeoutMs));
  return Promise.race([work, timeout]);
}
