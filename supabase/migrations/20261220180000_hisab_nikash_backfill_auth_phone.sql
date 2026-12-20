-- Copy the phone number (the part before @hisabnikash.com) into auth.users.phone for the accounts that
-- were created before the signup function started to set it. New signups get it from the function.
-- Safe to re-run: only rows with an empty phone are touched, and a number already used by another row is skipped.
update auth.users u
set phone = split_part(u.email, '@', 1),
    phone_confirmed_at = coalesce(u.phone_confirmed_at, now())
where u.email like '%@hisabnikash.com'
  and (u.phone is null or u.phone = '')
  and split_part(u.email, '@', 1) ~ '^01[3-9][0-9]{8}$'
  and not exists (
    select 1 from auth.users o
    where o.phone = split_part(u.email, '@', 1) and o.id <> u.id
  );
