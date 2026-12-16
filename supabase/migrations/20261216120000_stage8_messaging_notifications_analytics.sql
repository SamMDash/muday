-- Stage 8: reliable chat notifications, realtime delivery, and privacy-safe event analytics.

-- The client subscribes to these tables; without publication membership the
-- subscriptions silently receive no Postgres change events.
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime'
      AND schemaname = 'public'
      AND tablename = 'chat_messages'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.chat_messages;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime'
      AND schemaname = 'public'
      AND tablename = 'notifications'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.notifications;
  END IF;
END;
$$;

-- A stable key makes notification generation safe under retries and replay.
ALTER TABLE public.notifications
  ADD COLUMN IF NOT EXISTS dedupe_key text;

CREATE UNIQUE INDEX IF NOT EXISTS idx_notifications_user_dedupe
  ON public.notifications (user_id, dedupe_key)
  WHERE dedupe_key IS NOT NULL;

-- Capture only authenticated, consented product events. No message bodies,
-- addresses, payment credentials, or other free-form personal data belong here.
CREATE TABLE IF NOT EXISTS public.analytics_events (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  event_name text NOT NULL CHECK (event_name ~ '^[a-z][a-z0-9_]{0,63}$'),
  event_properties jsonb NOT NULL DEFAULT '{}'::jsonb
    CHECK (jsonb_typeof(event_properties) = 'object')
    CHECK (octet_length(event_properties::text) <= 4096),
  platform text NOT NULL DEFAULT 'unknown'
    CHECK (platform IN ('android', 'ios', 'web', 'windows', 'macos', 'linux', 'unknown')),
  app_version text NOT NULL DEFAULT 'unknown'
    CHECK (length(app_version) <= 32),
  occurred_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.analytics_events ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.analytics_events FROM PUBLIC, anon;
GRANT INSERT ON public.analytics_events TO authenticated;

DROP POLICY IF EXISTS "Users can record their own analytics events"
  ON public.analytics_events;
CREATE POLICY "Users can record their own analytics events"
  ON public.analytics_events
  FOR INSERT TO authenticated
  WITH CHECK (user_id = (SELECT auth.uid()));

CREATE INDEX IF NOT EXISTS idx_analytics_events_occurred_at
  ON public.analytics_events (occurred_at DESC);
CREATE INDEX IF NOT EXISTS idx_analytics_events_name_time
  ON public.analytics_events (event_name, occurred_at DESC);

-- Admin-only aggregate access; raw event rows remain unavailable to clients.
CREATE OR REPLACE FUNCTION public.get_admin_engagement_summary(p_days integer DEFAULT 30)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_days integer := LEAST(GREATEST(COALESCE(p_days, 30), 1), 90);
  v_result jsonb;
BEGIN
  IF auth.uid() IS NULL OR NOT public.is_admin(auth.uid()) THEN
    RAISE EXCEPTION 'Administrator access required.'
      USING ERRCODE = '42501';
  END IF;

  SELECT jsonb_build_object(
    'period_days', v_days,
    'event_count', COUNT(*),
    'active_users', COUNT(DISTINCT user_id),
    'events_by_type', COALESCE((
      SELECT jsonb_object_agg(event_name, event_count)
      FROM (
        SELECT event_name, COUNT(*) AS event_count
        FROM public.analytics_events
        WHERE occurred_at >= now() - make_interval(days => v_days)
        GROUP BY event_name
      ) event_totals
    ), '{}'::jsonb),
    'daily_events', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'date', event_date,
        'count', event_count,
        'active_users', active_users
      ) ORDER BY event_date)
      FROM (
        SELECT occurred_at::date AS event_date,
               COUNT(*) AS event_count,
               COUNT(DISTINCT user_id) AS active_users
        FROM public.analytics_events
        WHERE occurred_at >= now() - make_interval(days => v_days)
        GROUP BY occurred_at::date
      ) daily_totals
    ), '[]'::jsonb)
  )
  INTO v_result
  FROM public.analytics_events
  WHERE occurred_at >= now() - make_interval(days => v_days);

  RETURN COALESCE(v_result, '{}'::jsonb);
END;
$$;

REVOKE ALL ON FUNCTION public.get_admin_engagement_summary(integer)
  FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_admin_engagement_summary(integer)
  TO authenticated;

-- Reject abusive or malformed message inserts before creating a notification.
CREATE OR REPLACE FUNCTION public.validate_chat_message_and_notify()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_preferences jsonb;
  v_message_preview text;
BEGIN
  IF NEW.sender_id = NEW.receiver_id THEN
    RAISE EXCEPTION 'You cannot send a message to yourself.'
      USING ERRCODE = '23514';
  END IF;

  IF NEW.type NOT IN ('text', 'product_reference') THEN
    RAISE EXCEPTION 'Unsupported message type.'
      USING ERRCODE = '23514';
  END IF;

  IF length(btrim(NEW.message)) > 4000 THEN
    RAISE EXCEPTION 'Message exceeds the 4000 character limit.'
      USING ERRCODE = '23514';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.user_blocks b
    WHERE (b.blocker_id = NEW.sender_id AND b.blocked_id = NEW.receiver_id)
       OR (b.blocker_id = NEW.receiver_id AND b.blocked_id = NEW.sender_id)
  ) THEN
    RAISE EXCEPTION 'Messaging is unavailable for this conversation.'
      USING ERRCODE = '42501';
  END IF;

  SELECT COALESCE(p.notification_preferences, '{}'::jsonb)
    INTO v_preferences
  FROM public.profiles p
  WHERE p.id = NEW.receiver_id;

  -- Respect the recipient's in-app notification controls. Push delivery is
  -- separately governed by the device-level push preference.
  IF COALESCE((v_preferences ->> 'pauseAll')::boolean, false)
     OR COALESCE((v_preferences ->> 'messageAlerts')::boolean, true) = false THEN
    RETURN NEW;
  END IF;

  v_message_preview := NULLIF(btrim(NEW.message), '');
  IF v_message_preview IS NULL THEN
    v_message_preview := 'Sent you an attachment.';
  ELSIF length(v_message_preview) > 140 THEN
    v_message_preview := left(v_message_preview, 137) || '...';
  END IF;

  INSERT INTO public.notifications (
    user_id, title, body, type, data, is_read, dedupe_key
  )
  VALUES (
    NEW.receiver_id,
    'New message',
    v_message_preview,
    'message',
    jsonb_build_object(
      'path', '/chat',
      'messageId', NEW.id,
      'productId', NEW.product_id,
      'senderId', NEW.sender_id
    ),
    false,
    'chat-message:' || NEW.id::text
  )
  ON CONFLICT (user_id, dedupe_key)
    WHERE dedupe_key IS NOT NULL
  DO NOTHING;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS validate_chat_message_and_notify
  ON public.chat_messages;
CREATE TRIGGER validate_chat_message_and_notify
  BEFORE INSERT ON public.chat_messages
  FOR EACH ROW
  EXECUTE FUNCTION public.validate_chat_message_and_notify();

REVOKE ALL ON FUNCTION public.validate_chat_message_and_notify()
  FROM PUBLIC, anon, authenticated;
