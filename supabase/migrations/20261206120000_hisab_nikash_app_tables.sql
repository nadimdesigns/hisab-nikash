-- One cloud table per app. The shop app (হিসাব নিকাশ) keeps using hisab_nikash_records (the web app and the
-- earlier APKs use it too); each of the other four apps gets its own table with the same shape, row level
-- security and push function:
--   সমিতি      -> hisab_nikash_samity_records     / hisab_nikash_samity_sync_push
--   আয়-ব্যয়    -> hisab_nikash_ayo_byay_records   / hisab_nikash_ayo_byay_sync_push
--   বেতন বই    -> hisab_nikash_betan_boi_records  / hisab_nikash_betan_boi_sync_push
--   নর-সুন্দর   -> hisab_nikash_nor_sundor_records / hisab_nikash_nor_sundor_sync_push
-- Accounts (phone + PIN) are shared: one login works in every app, each app only reads and writes its own table.

DO $do$
DECLARE
  app text;
  shop_type text;
  pairs text[][] := ARRAY[['samity','samity'],['ayo_byay','personal'],['betan_boi','education'],['nor_sundor','salon']];
  i int;
BEGIN
  FOR i IN 1 .. array_length(pairs, 1) LOOP
    app := pairs[i][1];
    shop_type := pairs[i][2];

    EXECUTE format($t$
      CREATE TABLE public.hisab_nikash_%1$s_records (
        user_id   uuid        NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
        coll      text        NOT NULL CHECK (coll IN ('products','sales','purchases','dues','payments','profiles','meta')),
        id        text        NOT NULL,
        data      jsonb,
        deleted   boolean     NOT NULL DEFAULT false,
        ts        bigint      NOT NULL,
        synced_at timestamptz NOT NULL DEFAULT clock_timestamp(),
        PRIMARY KEY (user_id, coll, id)
      )$t$, app);

    EXECUTE format('CREATE INDEX hisab_nikash_%1$s_records_user_synced_idx ON public.hisab_nikash_%1$s_records (user_id, synced_at)', app);
    EXECUTE format('ALTER TABLE public.hisab_nikash_%1$s_records ENABLE ROW LEVEL SECURITY', app);
    EXECUTE format('CREATE POLICY "hisab_nikash_%1$s_records_select_own" ON public.hisab_nikash_%1$s_records FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()))', app);
    EXECUTE format('CREATE POLICY "hisab_nikash_%1$s_records_insert_own" ON public.hisab_nikash_%1$s_records FOR INSERT TO authenticated WITH CHECK (user_id = (SELECT auth.uid()))', app);
    EXECUTE format('CREATE POLICY "hisab_nikash_%1$s_records_update_own" ON public.hisab_nikash_%1$s_records FOR UPDATE TO authenticated USING (user_id = (SELECT auth.uid())) WITH CHECK (user_id = (SELECT auth.uid()))', app);

    EXECUTE format($f$
      CREATE OR REPLACE FUNCTION public.hisab_nikash_%1$s_sync_push(records jsonb)
      RETURNS integer
      LANGUAGE plpgsql
      SECURITY INVOKER
      SET search_path = public
      AS $body$
      DECLARE
        written integer;
      BEGIN
        IF auth.uid() IS NULL THEN
          RAISE EXCEPTION 'not authenticated';
        END IF;
        WITH up AS (
          INSERT INTO public.hisab_nikash_%1$s_records AS r (user_id, coll, id, data, deleted, ts)
          SELECT
            auth.uid(),
            x->>'coll',
            x->>'id',
            CASE WHEN COALESCE((x->>'deleted')::boolean, false) THEN NULL ELSE x->'data' END,
            COALESCE((x->>'deleted')::boolean, false),
            (x->>'ts')::bigint
          FROM jsonb_array_elements(records) AS x
          ON CONFLICT (user_id, coll, id) DO UPDATE
            SET data = EXCLUDED.data,
                deleted = EXCLUDED.deleted,
                ts = EXCLUDED.ts,
                synced_at = clock_timestamp()
            WHERE r.ts < EXCLUDED.ts
          RETURNING 1
        )
        SELECT count(*) INTO written FROM up;
        RETURN written;
      END;
      $body$$f$, app);

    EXECUTE format('REVOKE ALL ON FUNCTION public.hisab_nikash_%1$s_sync_push(jsonb) FROM PUBLIC, anon', app);
    EXECUTE format('GRANT EXECUTE ON FUNCTION public.hisab_nikash_%1$s_sync_push(jsonb) TO authenticated', app);

    -- Accounts that already existed with this type (made in the web app / earlier APKs) get a copy of their data.
    EXECUTE format($c$
      INSERT INTO public.hisab_nikash_%1$s_records (user_id, coll, id, data, deleted, ts, synced_at)
      SELECT r.user_id, r.coll, r.id, r.data, r.deleted, r.ts, clock_timestamp()
      FROM public.hisab_nikash_records r
      JOIN auth.users u ON u.id = r.user_id
      WHERE u.raw_user_meta_data->>'shop_type' = %2$L
      ON CONFLICT DO NOTHING$c$, app, shop_type);
  END LOOP;
END
$do$;
