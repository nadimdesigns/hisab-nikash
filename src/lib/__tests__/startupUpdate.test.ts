import { describe, expect, it, vi } from "vitest";
import { runStartupUpdate } from "../startupUpdate";
import type { LatestBuild } from "../appUpdate";

const newer: LatestBuild = { version: "new", url: "u", checksum: "c" };

const deps = (over: Partial<Parameters<typeof runStartupUpdate>[0]> = {}) => ({
  fetchLatest: vi.fn(async () => newer as LatestBuild | null),
  prepare: vi.fn(async () => true),
  apply: vi.fn(async () => {}),
  current: "old",
  timeoutMs: 50,
  ...over,
});

describe("update before the app starts", () => {
  it("downloads and switches to a newer build", async () => {
    const d = deps();
    expect(await runStartupUpdate(d)).toBe(true);
    expect(d.prepare).toHaveBeenCalledWith(newer);
    expect(d.apply).toHaveBeenCalledWith(newer);
  });

  it("does nothing when already up to date or when there is no answer (offline)", async () => {
    const same = deps({ current: "new" });
    expect(await runStartupUpdate(same)).toBe(false);
    expect(same.prepare).not.toHaveBeenCalled();

    const offline = deps({ fetchLatest: vi.fn(async () => null) });
    expect(await runStartupUpdate(offline)).toBe(false);
    expect(offline.apply).not.toHaveBeenCalled();
  });

  it("starts the installed build when the download fails or the request throws", async () => {
    const failed = deps({ prepare: vi.fn(async () => false) });
    expect(await runStartupUpdate(failed)).toBe(false);
    expect(failed.apply).not.toHaveBeenCalled();

    const boom = deps({ fetchLatest: vi.fn(async () => { throw new Error("network"); }) });
    expect(await runStartupUpdate(boom)).toBe(false);
  });

  it("gives a newer build time to download, but not forever", async () => {
    const onNewer = vi.fn();
    // Known to be newer at once, the download takes 80 ms: longer than the answer limit (30 ms), shorter than the download limit.
    const ok = deps({ timeoutMs: 30, downloadTimeoutMs: 400, onNewer, prepare: vi.fn(() => new Promise<boolean>((r) => setTimeout(() => r(true), 80))) });
    expect(await runStartupUpdate(ok)).toBe(true);
    expect(onNewer).toHaveBeenCalledWith(newer);
    expect(ok.apply).toHaveBeenCalledWith(newer);

    const stuck = deps({ timeoutMs: 30, downloadTimeoutMs: 120, prepare: vi.fn(() => new Promise<boolean>(() => {})) });
    const t0 = Date.now();
    expect(await runStartupUpdate(stuck)).toBe(false);
    expect(Date.now() - t0).toBeLessThan(600);
    expect(stuck.apply).not.toHaveBeenCalled();
  });

  it("gives up on a slow network instead of blocking the app", async () => {
    const slow = deps({ fetchLatest: vi.fn(() => new Promise<LatestBuild | null>(() => {})) });
    const t0 = Date.now();
    expect(await runStartupUpdate(slow)).toBe(false);
    expect(Date.now() - t0).toBeLessThan(500);
    expect(slow.apply).not.toHaveBeenCalled();
  });
});
