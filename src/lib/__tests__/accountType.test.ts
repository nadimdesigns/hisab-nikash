import { beforeEach, describe, expect, it, vi } from "vitest";

const auth = {
  user: { id: "u1", user_metadata: {} as Record<string, unknown> } as { id: string; user_metadata: Record<string, unknown> } | null,
  error: null as unknown,
  updates: [] as unknown[],
};

vi.mock("@/integrations/supabase/client", () => ({
  supabase: {
    auth: {
      getUser: async () => ({ data: { user: auth.user }, error: auth.error }),
      updateUser: async (arg: unknown) => {
        auth.updates.push(arg);
        return { data: {}, error: null };
      },
    },
  },
}));

const KEY = "acct:u1:hisab-nikash-shop-type";

describe("account type (set once at signup, then permanent)", () => {
  beforeEach(() => {
    localStorage.clear();
    localStorage.setItem("hisab-nikash-active-account", "u1");
    auth.user = { id: "u1", user_metadata: {} };
    auth.error = null;
    auth.updates = [];
    vi.resetModules();
  });

  it("the server's type wins over what this phone had", async () => {
    localStorage.setItem(KEY, "grocery");
    auth.user = { id: "u1", user_metadata: { shop_type: "salon" } };
    const { settleAccountType } = await import("../accountType");
    await settleAccountType("u1");
    expect(localStorage.getItem(KEY)).toBe("salon");
    expect(auth.updates).toHaveLength(0); // nothing is written back to the server
  });

  it("a fresh phone gets the account's type from the server", async () => {
    auth.user = { id: "u1", user_metadata: { shop_type: "samity" } };
    const { settleAccountType } = await import("../accountType");
    await settleAccountType("u1");
    expect(localStorage.getItem(KEY)).toBe("samity");
  });

  it("an older account without a server type hands its local type to the server once", async () => {
    localStorage.setItem(KEY, "pharmacy");
    const { settleAccountType } = await import("../accountType");
    await settleAccountType("u1");
    await settleAccountType("u1"); // second call in the same page load does nothing
    expect(auth.updates).toEqual([{ data: { shop_type: "pharmacy" } }]);
    expect(localStorage.getItem(KEY)).toBe("pharmacy");
  });

  it("does nothing when offline or when the server has none and the phone has none", async () => {
    const { settleAccountType } = await import("../accountType");
    auth.error = new Error("offline");
    auth.user = null;
    await settleAccountType("u1");
    auth.error = null;
    auth.user = { id: "u1", user_metadata: {} };
    await settleAccountType("u1");
    expect(auth.updates).toHaveLength(0);
    expect(localStorage.getItem(KEY)).toBeNull();
  });

  it("ignores a type it does not know", async () => {
    localStorage.setItem(KEY, "grocery");
    auth.user = { id: "u1", user_metadata: { shop_type: "nonsense" } };
    const { settleAccountType, saveAccountType } = await import("../accountType");
    await settleAccountType("u1");
    await saveAccountType("nonsense");
    expect(localStorage.getItem(KEY)).toBe("grocery");
    // The unknown server value is ignored: the phone's valid type is kept (and handed to the server); "nonsense" is never written.
    expect(auth.updates).toEqual([{ data: { shop_type: "grocery" } }]);
  });

  it("saveAccountType stores the signup choice with the account", async () => {
    const { saveAccountType } = await import("../accountType");
    await saveAccountType("education");
    expect(auth.updates).toEqual([{ data: { shop_type: "education" } }]);
  });
});
