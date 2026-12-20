-- One account per phone number PER APP. The shop app (dokan, also the web app) keeps <digits>@hisabnikash.com,
-- the other apps use <digits>@<app>.hisabnikash.com. The login screen asks which one exists.
DROP FUNCTION IF EXISTS public.hisab_nikash_phone_has_account(text);

CREATE OR REPLACE FUNCTION public.hisab_nikash_phone_has_account(_phone text, _app text DEFAULT 'dokan')
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM auth.users
    WHERE email = regexp_replace(coalesce(_phone, ''), '\D', '', 'g')
      || CASE WHEN coalesce(_app, 'dokan') IN ('', 'dokan') THEN '@hisabnikash.com'
              ELSE '@' || _app || '.hisabnikash.com' END
  )
$$;

REVOKE ALL ON FUNCTION public.hisab_nikash_phone_has_account(text, text) FROM public;
GRANT EXECUTE ON FUNCTION public.hisab_nikash_phone_has_account(text, text) TO anon, authenticated;
