import { useEffect, useRef, useState } from "react";
import { Link, useLocation, useNavigate } from "react-router-dom";
import { z } from "zod";
import { Card, CardContent } from "@/components/ui/card";
import { Label } from "@/components/ui/label";
import { InputOTP, InputOTPGroup, InputOTPSlot } from "@/components/ui/input-otp";
import { useAuth } from "@/lib/auth";
import { holdUpdates } from "@/lib/updateGate";
import { readOtaLog } from "@/lib/otaLog";
import { IS_APK } from "@/lib/appTarget";
import { activateAccount, getActiveAccount } from "@/lib/accountScope";
import { supabase } from "@/integrations/supabase/client";
import { toast } from "@/hooks/use-toast";
import { typography } from "@/lib/typography";
import { cn } from "@/lib/utils";
import { APP_NAME } from "@/lib/copy";

const PHONE_DOMAIN = "hisabnikash.com";
const authEmailFor = (phone: string) => `${phone.replace(/\D/g, "")}@${PHONE_DOMAIN}`;
const authPasswordFor = (pin: string) => `H1${pin}`;

const phoneSchema = z
  .string()
  .trim()
  .regex(/^01[3-9]\d{8}$/, { message: "সঠিক মোবাইল নম্বর দিন (যেমন: 01712345678)" });

const pinSchema = z.string().regex(/^\d{4}$/, { message: "পিন ৪ সংখ্যার হতে হবে" });

type FieldErrors = {
  phone?: string;
  pin?: string;
  form?: string;
};

/**
 * Dedicated login-only page used after logout (/signin).
 * Keeps returning users out of the onboarding flow completely (no back button to onboarding steps).
 */
const SignIn = () => {
  const navigate = useNavigate();
  const location = useLocation();
  const { session, loading } = useAuth();
  const from = (location.state as { from?: { pathname: string } } | null)?.from?.pathname || "/";

  const [phone, setPhone] = useState("");
  const [accountExists, setAccountExists] = useState<boolean | null>(null);
  const [checkingPhone, setCheckingPhone] = useState(false);
  const [pin, setPin] = useState("");
  const [submitting, setSubmitting] = useState(false);
  const [errors, setErrors] = useState<FieldErrors>({});

  const otaNote = (() => {
    if (!IS_APK) return null;
    const log = readOtaLog();
    const last = log[log.length - 1];
    if (!last || /started fine/.test(last.msg) || Date.now() - last.at > 10 * 60_000) return null;
    return { text: last.msg, problem: /failed|needs a newer|no checksum|HTTP/i.test(last.msg) };
  })();

  useEffect(() => holdUpdates(), []);

  useEffect(() => {
    if (!loading && session) {
      navigate(from, { replace: true });
    }
  }, [loading, session, from, navigate]);

  const mapAuthError = (msg: string): string => {
    const m = msg.toLowerCase();
    if (m.includes("email address") || m.includes("invalid email"))
      return "মোবাইল নম্বরটি সঠিক নয়।";
    if (m.includes("not confirmed")) return "অ্যাকাউন্টটি নিশ্চিত করা হয়নি।";
    if (m.includes("invalid login credentials"))
      return "মোবাইল নম্বর বা পিন ভুল।";
    if (m.includes("rate limit")) return "অনেকবার চেষ্টা হয়েছে, একটু পরে আবার চেষ্টা করুন।";
    return msg;
  };

  const phoneCheckToken = useRef(0);

  const lookupPhone = async (value: string) => {
    const token = ++phoneCheckToken.current;
    setCheckingPhone(true);
    let exists = true;
    try {
      const { data, error } = await supabase.rpc("hisab_nikash_phone_has_account", { _phone: value });
      // On a lookup error allow PIN entry so sign-in can still proceed or show a clear error.
      exists = error ? true : !!data;
    } catch {
      exists = true;
    }
    if (token !== phoneCheckToken.current) return;
    setAccountExists(exists);
    setCheckingPhone(false);
  };

  const handlePhoneChange = (raw: string) => {
    let v = raw.replace(/\D/g, "");
    if (v.length === 10 && v[0] !== "0") v = `0${v}`;
    v = v.slice(0, 11);
    setPhone(v);

    phoneCheckToken.current++;
    setAccountExists(null);
    setCheckingPhone(false);
    setPin("");
    setErrors({});

    if (v.length === 11) {
      const parsed = phoneSchema.safeParse(v);
      if (!parsed.success) {
        setErrors({ phone: parsed.error.issues[0]?.message });
        return;
      }
      void lookupPhone(parsed.data);
    }
  };

  const submitLogin = async (pinValue: string) => {
    if (submitting || !accountExists) return;

    const parsedPin = pinSchema.safeParse(pinValue);
    if (!parsedPin.success) {
      setErrors({ pin: parsedPin.error.issues[0]?.message });
      return;
    }

    setErrors({});
    setSubmitting(true);
    const releaseUpdates = holdUpdates();

    try {
      const { data, error } = await supabase.auth.signInWithPassword({
        email: authEmailFor(phone),
        password: authPasswordFor(parsedPin.data),
      });
      if (error) {
        setErrors({ form: mapAuthError(error.message) });
        setPin("");
        return;
      }
      toast({ title: "স্বাগতম", description: "লগইন সফল হয়েছে।" });
      const accountId = data.user?.id;
      if (accountId && getActiveAccount() !== accountId) {
        activateAccount(accountId, { isNew: false });
        window.location.replace(from);
        return;
      }
      navigate(from, { replace: true });
    } finally {
      releaseUpdates();
      setSubmitting(false);
    }
  };

  const otpSlotClass = (hasError?: string) =>
    cn(
      "h-auto aspect-square w-full rounded-2xl border border-input bg-white text-lg font-semibold shadow-sm dark:bg-white/10",
      hasError && "border-destructive text-destructive",
    );

  return (
    <main className="min-h-[100svh] w-full bg-background flex flex-col items-center justify-start p-3 sm:p-4 pt-[max(20px,env(safe-area-inset-top))] pb-10 overflow-y-auto">
      <Card className="w-full max-w-lg rounded-[28px] border border-brand-200 dark:border-brand-800/30 overflow-hidden bg-card transition-all my-0">
        <div className="relative bg-gradient-to-br from-brand-100 to-brand-50 border-b border-brand-200 px-5 pt-5 pb-5 flex flex-col items-center justify-center gap-3 text-center dark:from-brand-950/50 dark:to-brand-900/20 dark:border-brand-800/40">
          <img
            src="/logo.webp?v=7"
            alt={APP_NAME}
            className="relative h-[78px] w-[78px] shrink-0 object-contain"
          />
          <span className="relative whitespace-nowrap text-xl sm:text-2xl font-bold text-gray-950 dark:text-white leading-tight tracking-tight">
            {APP_NAME}
          </span>
        </div>

        <CardContent className="bg-brand-50/70 px-4 sm:px-6 pt-5 pb-6 dark:bg-brand-950/20">
          <div className="space-y-4">
            <div className="text-center space-y-1">
              <h2 className={typography("h4", "text-foreground font-bold")}>লগইন করুন</h2>
              <p className={typography("muted", "text-xs")}>আপনার মোবাইল নম্বর ও ৪ সংখ্যার পিন দিন</p>
            </div>

            <form onSubmit={(e) => e.preventDefault()} className="space-y-3.5" noValidate>
              <div className="space-y-1.5">
                <Label htmlFor="signin-phone" className={typography("body-strong")}>
                  মোবাইল নম্বর
                </Label>
                <div
                  className={cn(
                    "flex h-12 w-full items-center rounded-2xl border border-input bg-white shadow-sm transition-all dark:bg-white/10 overflow-hidden",
                    "focus-within:border-brand-600 focus-within:ring-2 focus-within:ring-brand-600/30",
                    errors.phone && "border-destructive focus-within:border-destructive focus-within:ring-destructive/30",
                  )}
                >
                  <span className="inline-flex h-full shrink-0 select-none items-center border-r border-input bg-brand-50/50 px-3.5 text-sm font-semibold text-muted-foreground dark:bg-white/5">
                    +88
                  </span>
                  <input
                    id="signin-phone"
                    type="text"
                    inputMode="numeric"
                    pattern="[0-9]*"
                    autoComplete="tel-national"
                    autoFocus
                    maxLength={11}
                    placeholder="01XXXXXXXXX"
                    value={phone}
                    disabled={submitting}
                    onChange={(e) => handlePhoneChange(e.target.value)}
                    className="h-full w-full bg-transparent px-3.5 text-[15px] outline-none placeholder:text-muted-foreground/60 border-none focus:outline-none focus:ring-0 text-foreground"
                  />
                </div>
                {errors.phone && (
                  <p className={typography("muted", "text-destructive text-xs")}>{errors.phone}</p>
                )}
              </div>

              {checkingPhone && (
                <p className={typography("muted", "text-xs text-center")}>যাচাই হচ্ছে…</p>
              )}

              {!checkingPhone && accountExists === false && (
                <div className="rounded-2xl border border-amber-200 bg-amber-50/80 px-4 py-3 text-center space-y-1.5 dark:border-amber-500/25 dark:bg-amber-500/10">
                  <p className="text-xs font-medium text-amber-900 dark:text-amber-200">
                    এই নম্বরে কোনো অ্যাকাউন্ট পাওয়া যায়নি।
                  </p>
                  <Link
                    to="/login"
                    className="inline-block text-xs font-semibold text-brand-700 hover:underline dark:text-brand-300"
                  >
                    নতুন অ্যাকাউন্ট তৈরি করুন →
                  </Link>
                </div>
              )}

              {!checkingPhone && accountExists === true && (
                <div className="space-y-3.5 animate-in fade-in slide-in-from-top-2 duration-300">
                  <p className="text-center text-xs font-semibold text-brand-700 dark:text-brand-300">
                    অ্যাকাউন্ট পাওয়া গেছে, পিন দিন
                  </p>

                  <div className="space-y-1.5">
                    <Label htmlFor="signin-pin" className={typography("body-strong")}>
                      আপনার ৪ সংখ্যার পিন
                    </Label>
                    <InputOTP
                      id="signin-pin"
                      maxLength={4}
                      value={pin}
                      disabled={submitting}
                      onChange={(v) => {
                        setPin(v);
                        if (errors.pin || errors.form)
                          setErrors((prev) => ({ ...prev, pin: undefined, form: undefined }));
                      }}
                      onComplete={(v) => void submitLogin(v)}
                      pattern="^[0-9]+$"
                      inputMode="numeric"
                      autoFocus
                    >
                      <InputOTPGroup className="w-full grid grid-cols-4 gap-3">
                        <InputOTPSlot index={0} className={otpSlotClass(errors.pin)} />
                        <InputOTPSlot index={1} className={otpSlotClass(errors.pin)} />
                        <InputOTPSlot index={2} className={otpSlotClass(errors.pin)} />
                        <InputOTPSlot index={3} className={otpSlotClass(errors.pin)} />
                      </InputOTPGroup>
                    </InputOTP>
                    {errors.pin && (
                      <p className={typography("muted", "text-destructive text-xs")}>{errors.pin}</p>
                    )}
                  </div>

                  {submitting && (
                    <p className={typography("muted", "text-xs text-center")}>লগইন হচ্ছে…</p>
                  )}
                </div>
              )}

              {errors.form && (
                <p role="alert" className={typography("muted", "text-destructive text-xs text-center")}>
                  {errors.form}
                </p>
              )}
            </form>
          </div>
        </CardContent>
      </Card>

      <p className="mt-3 text-center text-[11px] text-muted-foreground">সংস্করণ {String(__APP_VERSION__).slice(0, 7)}</p>
      {otaNote && (
        <p className={cn("mt-1 px-4 text-center text-[11px]", otaNote.problem ? "text-rose-600 dark:text-rose-300" : "text-muted-foreground")}>
          আপডেট: {otaNote.text}
        </p>
      )}
    </main>
  );
};

export default SignIn;
