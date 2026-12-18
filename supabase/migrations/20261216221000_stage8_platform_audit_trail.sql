-- B7 foundation: append-only, value-minimising audit trail for critical platform records.
CREATE TABLE IF NOT EXISTS public.platform_audit_logs (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  actor_id uuid,
  actor_role text NOT NULL DEFAULT 'unknown',
  action text NOT NULL CHECK (action IN ('INSERT', 'UPDATE', 'DELETE')),
  entity_table text NOT NULL,
  entity_id text,
  changed_fields text[] NOT NULL DEFAULT ARRAY[]::text[],
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT platform_audit_logs_metadata_object_check
    CHECK (jsonb_typeof(metadata) = 'object'),
  CONSTRAINT platform_audit_logs_changed_fields_array_check
    CHECK (array_position(changed_fields, NULL) IS NULL)
);

COMMENT ON TABLE public.platform_audit_logs IS
  'Append-only audit metadata for critical marketplace changes; stores field names, never row values.';

CREATE INDEX IF NOT EXISTS idx_platform_audit_logs_created_at
  ON public.platform_audit_logs (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_platform_audit_logs_entity
  ON public.platform_audit_logs (entity_table, entity_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_platform_audit_logs_actor
  ON public.platform_audit_logs (actor_id, created_at DESC);

ALTER TABLE public.platform_audit_logs ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.platform_audit_logs FROM PUBLIC, anon, authenticated;
GRANT SELECT ON TABLE public.platform_audit_logs TO authenticated;
GRANT ALL ON TABLE public.platform_audit_logs TO service_role;

DROP POLICY IF EXISTS "Admins can read platform audit logs" ON public.platform_audit_logs;
CREATE POLICY "Admins can read platform audit logs"
  ON public.platform_audit_logs
  FOR SELECT
  TO authenticated
  USING ((SELECT public.is_admin((SELECT auth.uid()))));

CREATE OR REPLACE FUNCTION public.capture_platform_audit_log()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_old jsonb := '{}'::jsonb;
  v_new jsonb := '{}'::jsonb;
  v_actor_id uuid;
  v_actor_role text;
  v_entity_id text;
  v_changed_fields text[] := ARRAY[]::text[];
BEGIN
  v_actor_id := auth.uid();

  IF v_actor_id IS NOT NULL THEN
    SELECT p.role INTO v_actor_role
    FROM public.profiles AS p
    WHERE p.id = v_actor_id;
  END IF;

  v_actor_role := COALESCE(
    v_actor_role,
    CASE WHEN auth.role() = 'service_role' THEN 'service_role'
         ELSE COALESCE(auth.role(), 'unknown')
    END
  );

  IF TG_TABLE_NAME = 'orders'
     AND v_actor_role NOT IN ('admin', 'superadmin', 'service_role') THEN
    IF TG_OP = 'DELETE' THEN RETURN OLD; ELSE RETURN NEW; END IF;
  END IF;

  IF TG_OP IN ('UPDATE', 'DELETE') THEN
    v_old := to_jsonb(OLD);
  END IF;
  IF TG_OP IN ('INSERT', 'UPDATE') THEN
    v_new := to_jsonb(NEW);
  END IF;

  v_entity_id := COALESCE(
    v_new ->> 'id',
    v_old ->> 'id',
    v_new ->> 'key',
    v_old ->> 'key'
  );

  IF TG_OP = 'INSERT' THEN
    SELECT COALESCE(array_agg(k.key ORDER BY k.key), ARRAY[]::text[])
      INTO v_changed_fields
    FROM jsonb_object_keys(v_new) AS k(key);
  ELSIF TG_OP = 'DELETE' THEN
    SELECT COALESCE(array_agg(k.key ORDER BY k.key), ARRAY[]::text[])
      INTO v_changed_fields
    FROM jsonb_object_keys(v_old) AS k(key);
  ELSE
    SELECT COALESCE(array_agg(COALESCE(n.key, o.key) ORDER BY COALESCE(n.key, o.key)), ARRAY[]::text[])
      INTO v_changed_fields
    FROM jsonb_each(v_new) AS n
    FULL OUTER JOIN jsonb_each(v_old) AS o USING (key)
    WHERE n.key IS NULL OR o.key IS NULL OR n.value IS DISTINCT FROM o.value;
  END IF;

  IF cardinality(v_changed_fields) > 0 THEN
    INSERT INTO public.platform_audit_logs (
      actor_id, actor_role, action, entity_table, entity_id,
      changed_fields, metadata
    )
    VALUES (
      v_actor_id, v_actor_role, TG_OP, TG_TABLE_NAME, v_entity_id,
      v_changed_fields,
      jsonb_build_object('source', 'database_trigger', 'trigger', TG_NAME)
    );
  END IF;

  IF TG_OP = 'DELETE' THEN RETURN OLD; ELSE RETURN NEW; END IF;
END;
$function$;

REVOKE ALL ON FUNCTION public.capture_platform_audit_log() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_platform_audit_profiles ON public.profiles;
CREATE TRIGGER trg_platform_audit_profiles
AFTER INSERT OR UPDATE OR DELETE ON public.profiles
FOR EACH ROW EXECUTE FUNCTION public.capture_platform_audit_log();

DROP TRIGGER IF EXISTS trg_platform_audit_seller_profiles ON public.seller_profiles;
CREATE TRIGGER trg_platform_audit_seller_profiles
AFTER INSERT OR UPDATE OR DELETE ON public.seller_profiles
FOR EACH ROW EXECUTE FUNCTION public.capture_platform_audit_log();

DROP TRIGGER IF EXISTS trg_platform_audit_products ON public.products;
CREATE TRIGGER trg_platform_audit_products
AFTER INSERT OR UPDATE OR DELETE ON public.products
FOR EACH ROW EXECUTE FUNCTION public.capture_platform_audit_log();

DROP TRIGGER IF EXISTS trg_platform_audit_app_settings ON public.app_settings;
CREATE TRIGGER trg_platform_audit_app_settings
AFTER INSERT OR UPDATE OR DELETE ON public.app_settings
FOR EACH ROW EXECUTE FUNCTION public.capture_platform_audit_log();

DROP TRIGGER IF EXISTS trg_platform_audit_content_reports ON public.content_reports;
CREATE TRIGGER trg_platform_audit_content_reports
AFTER INSERT OR UPDATE OR DELETE ON public.content_reports
FOR EACH ROW EXECUTE FUNCTION public.capture_platform_audit_log();

DROP TRIGGER IF EXISTS trg_platform_audit_orders ON public.orders;
CREATE TRIGGER trg_platform_audit_orders
AFTER UPDATE OR DELETE ON public.orders
FOR EACH ROW EXECUTE FUNCTION public.capture_platform_audit_log();
