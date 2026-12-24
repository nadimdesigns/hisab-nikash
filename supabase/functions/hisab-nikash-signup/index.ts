import { createClient } from "npm:@supabase/supabase-js@2";

// Phone + PIN signup for Hisab Nikash.
//
// Accounts are stored as <digits>@hisabnikash.com (shop app) or <digits>@<app>.hisabnikash.com with password "H1<pin>" (the
// same mapping the client uses to sign in). No mail is ever sent: the user is
// created already-confirmed through the admin API, so nothing depends on the
// project's "Confirm email" setting and no auth.users trigger is needed.
// Only this app's synthetic addresses can be created here.
//
// Abuse guard: at most MAX_PER_HOUR signup attempts per client IP per hour,
// tracked in hisab_nikash_signup_attempts (service role only).

const MAX_PER_HOUR = 10;
const APPS = ["dokan", "samity", "ayobyay", "norsundor"];

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, "Content-Type": "application/json" },
  });

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response(null, { headers: CORS });
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);

  let body: { phone?: unknown; pin?: unknown; app?: unknown };
  try {
    body = await req.json();
  } catch {
    return json({ error: "invalid_body" }, 400);
  }

  const phone = String(body.phone ?? "").replace(/\D/g, "");
  const pin = String(body.pin ?? "");
  if (!/^01[3-9]\d{8}$/.test(phone)) return json({ error: "invalid_phone" }, 400);
  if (!/^\d{4}$/.test(pin)) return json({ error: "invalid_pin" }, 400);

  // Every app has its own accounts: dokan (and the web app, which sends no app) = <phone>@hisabnikash.com,
  // the others <phone>@<app>.hisabnikash.com, so the same phone number can sign up once in each app.
  const app = String(body.app ?? "dokan");
  if (!APPS.includes(app)) return json({ error: "invalid_app" }, 400);
  const isDokan = app === "dokan";

  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { persistSession: false, autoRefreshToken: false } },
  );

  const ip = (req.headers.get("x-forwarded-for") ?? "").split(",")[0].trim() || "unknown";
  const since = new Date(Date.now() - 60 * 60 * 1000).toISOString();
  const { count } = await admin
    .from("hisab_nikash_signup_attempts")
    .select("id", { count: "exact", head: true })
    .eq("ip", ip)
    .gte("created_at", since);
  if ((count ?? 0) >= MAX_PER_HOUR) return json({ error: "rate_limited" }, 429);
  await admin.from("hisab_nikash_signup_attempts").insert({ ip });
  // Keep the log small: drop anything older than a day.
  await admin
    .from("hisab_nikash_signup_attempts")
    .delete()
    .lt("created_at", new Date(Date.now() - 24 * 60 * 60 * 1000).toISOString());

  const { error } = await admin.auth.admin.createUser({
    email: isDokan ? `${phone}@hisabnikash.com` : `${phone}@${app}.hisabnikash.com`,
    password: `H1${pin}`,
    email_confirm: true,
    user_metadata: { app, phone },
    // The number lives in the email and in user_metadata. auth.users.phone stays empty on purpose: the admin API only
    // accepts E.164 there ("+8801..."), which made every signup that sent the local 01... form fail.
  });

  if (error) {
    const exists = /already|registered|exists/i.test(error.message) ||
      ["email_exists", "phone_exists"].includes((error as { code?: string }).code ?? "");
    if (exists) return json({ error: "already_registered" }, 409);
    console.error("createUser failed", error.message);
    return json({ error: "signup_failed" }, 500);
  }
  return json({ ok: true });
});
