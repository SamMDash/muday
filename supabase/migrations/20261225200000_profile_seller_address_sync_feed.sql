-- Extend the authenticated user's durable change feed to profile, seller,
-- and address records. Payloads are explicit allow-lists: email identity,
-- registration/payment data, and unrelated privileged fields never enter
-- this feed. Role and seller approval flags are server-authored read state.
alter table public.user_sync_changes
  drop constraint if exists user_sync_changes_entity_type_check;

alter table public.user_sync_changes
  add constraint user_sync_changes_entity_type_check
  check (entity_type in (
    'cart_snapshot',
    'wishlist_snapshot',
    'chat_message',
    'chat_conversation',
    'chat_unread_count',
    'order',
    'profile',
    'seller_profile',
    'profile_address'
  ));

create index if not exists user_sync_changes_profile_owner_sequence_idx
  on public.user_sync_changes (user_id, sequence)
  where entity_type in ('profile', 'seller_profile', 'profile_address');

-- A profile feed is private to its owner and contains display/contact
-- preferences plus the server-authored role. Email and registration-fee
-- state are excluded.
create or replace function private.capture_profile_sync_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_owner uuid;
  v_payload jsonb;
  v_deleted_at bigint;
  v_seller public.seller_profiles%rowtype;
begin
  if tg_op = 'DELETE' then
    v_owner := old.id;
    -- Account deletion already revokes the session and cascades private local
    -- data. Do not insert a feed row whose auth.users FK is being deleted.
    if not exists (select 1 from auth.users u where u.id = v_owner) then
      return old;
    end if;
    v_payload := '{}'::jsonb;
    v_deleted_at := (extract(epoch from pg_catalog.clock_timestamp()) * 1000)::bigint;
  else
    v_owner := new.id;
    v_payload := pg_catalog.jsonb_build_object(
      'id', new.id,
      'name', new.name,
      'display_name', new.display_name,
      'role', new.role,
      'phone_number', new.phone_number,
      'photo_url', new.photo_url,
      'notification_preferences', coalesce(new.notification_preferences, '{}'::jsonb),
      'created_at', new.created_at,
      'updated_at', new.updated_at
    );
    v_deleted_at := null;
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(v_owner::text, 0)
  );
  insert into public.user_sync_changes(user_id, entity_type, entity_id, payload, deleted_at)
  values (v_owner, 'profile', v_owner::text, v_payload, v_deleted_at);

  -- A seller's public-facing identity is cached inside the seller projection.
  -- Emit a matching seller-profile version when profile identity fields change.
  if tg_op <> 'DELETE' then
    select sp.* into v_seller
      from public.seller_profiles sp
      where sp.id = v_owner;
    if found then
      insert into public.user_sync_changes(user_id, entity_type, entity_id, payload, deleted_at)
      values (
        v_owner,
        'seller_profile',
        v_owner::text,
        pg_catalog.jsonb_build_object(
          'id', v_owner,
          'name', new.name,
          'display_name', coalesce(new.display_name, new.name),
          'role', new.role,
          'photo_url', new.photo_url,
          'created_at', new.created_at,
          'seller_profile', pg_catalog.jsonb_build_object(
            'id', v_seller.id,
            'shop_name', v_seller.shop_name,
            'business_name', v_seller.business_name,
            'logo_url', v_seller.logo_url,
            'business_category', v_seller.business_category,
            'business_images', coalesce(v_seller.business_images, array[]::text[]),
            'specialties', coalesce(v_seller.specialties, array[]::text[]),
            'approval_status', v_seller.approval_status,
            'is_verified', v_seller.is_verified,
            'registration_type', v_seller.registration_type,
            'business_description', v_seller.business_description,
            'business_type', v_seller.business_type,
            'business_address', coalesce(v_seller.business_address, '{}'::jsonb),
            'website', v_seller.website,
            'social_media', coalesce(v_seller.social_media, '{}'::jsonb),
            'established_year', v_seller.established_year,
            'rating', v_seller.rating,
            'total_sales', v_seller.total_sales,
            'followers_count', v_seller.followers_count,
            'updated_at', v_seller.updated_at
          )
        ),
        null
      );
    end if;
  end if;

  if tg_op = 'DELETE' then return old; else return new; end if;
end;
$$;

revoke all on function private.capture_profile_sync_change()
  from public, anon, authenticated;

drop trigger if exists capture_profile_sync_change on public.profiles;
create trigger capture_profile_sync_change
  after insert or update or delete on public.profiles
  for each row execute function private.capture_profile_sync_change();

-- Seller feed rows are visible only to the seller account that owns the
-- seller profile. Public seller discovery remains on its existing read path.
-- Approval/verification values are copied from server-managed columns; email
-- and report moderation fields are deliberately omitted.
create or replace function private.capture_seller_profile_sync_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_owner uuid;
  v_payload jsonb;
  v_deleted_at bigint;
  v_profile_name text;
  v_display_name text;
  v_profile_role text;
  v_photo_url text;
  v_profile_created_at timestamptz;
begin
  if tg_op = 'DELETE' then
    v_owner := old.id;
    if not exists (select 1 from auth.users u where u.id = v_owner) then
      return old;
    end if;
    v_payload := '{}'::jsonb;
    v_deleted_at := (extract(epoch from pg_catalog.clock_timestamp()) * 1000)::bigint;
  else
    v_owner := new.id;
    select p.name, p.display_name, p.role, p.photo_url, p.created_at
      into v_profile_name, v_display_name, v_profile_role, v_photo_url, v_profile_created_at
      from public.profiles p
      where p.id = v_owner;

    -- Keep the public-profile nesting expected by SellerItem. Role and
    -- approval flags are server-authored; email and report moderation data
    -- are deliberately omitted.
    v_payload := pg_catalog.jsonb_build_object(
      'id', new.id,
      'name', coalesce(v_profile_name, 'Seller'),
      'display_name', coalesce(v_display_name, v_profile_name, 'Seller'),
      'role', coalesce(v_profile_role, 'seller'),
      'photo_url', v_photo_url,
      'created_at', coalesce(v_profile_created_at, new.created_at),
      'seller_profile', pg_catalog.jsonb_build_object(
        'id', new.id,
        'shop_name', new.shop_name,
        'business_name', new.business_name,
        'logo_url', new.logo_url,
        'business_category', new.business_category,
        'business_images', coalesce(new.business_images, array[]::text[]),
        'specialties', coalesce(new.specialties, array[]::text[]),
        'approval_status', new.approval_status,
        'is_verified', new.is_verified,
        'registration_type', new.registration_type,
        'business_description', new.business_description,
        'business_type', new.business_type,
        'business_address', coalesce(new.business_address, '{}'::jsonb),
        'website', new.website,
        'social_media', coalesce(new.social_media, '{}'::jsonb),
        'established_year', new.established_year,
        'rating', new.rating,
        'total_sales', new.total_sales,
        'followers_count', new.followers_count,
        'updated_at', new.updated_at
      )
    );
    v_deleted_at := null;
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(v_owner::text, 0)
  );
  insert into public.user_sync_changes(user_id, entity_type, entity_id, payload, deleted_at)
  values (v_owner, 'seller_profile', v_owner::text, v_payload, v_deleted_at);

  if tg_op = 'DELETE' then return old; else return new; end if;
end;
$$;

revoke all on function private.capture_seller_profile_sync_change()
  from public, anon, authenticated;

drop trigger if exists capture_seller_profile_sync_change on public.seller_profiles;
create trigger capture_seller_profile_sync_change
  after insert or update or delete on public.seller_profiles
  for each row execute function private.capture_seller_profile_sync_change();

-- Address changes are private to the owning user. Deletes emit durable
-- tombstones; the same per-user transaction lock preserves feed commit order.
create or replace function private.capture_profile_address_sync_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_owner uuid;
  v_address_id uuid;
  v_payload jsonb;
  v_deleted_at bigint;
begin
  if tg_op = 'DELETE' then
    v_owner := old.user_id;
    if not exists (select 1 from auth.users u where u.id = v_owner) then
      return old;
    end if;
    v_address_id := old.id;
    v_payload := '{}'::jsonb;
    v_deleted_at := (extract(epoch from pg_catalog.clock_timestamp()) * 1000)::bigint;
  else
    v_owner := new.user_id;
    v_address_id := new.id;
    v_payload := pg_catalog.jsonb_build_object(
      'id', new.id,
      'user_id', new.user_id,
      'full_name', new.full_name,
      'phone_number', new.phone_number,
      'address_line1', new.address_line1,
      'address_line2', new.address_line2,
      'city', new.city,
      'state', new.state,
      'postal_code', new.postal_code,
      'country', new.country,
      'is_default', new.is_default,
      'created_at', new.created_at,
      'updated_at', new.updated_at
    );
    v_deleted_at := null;
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(v_owner::text, 0)
  );
  insert into public.user_sync_changes(user_id, entity_type, entity_id, payload, deleted_at)
  values (v_owner, 'profile_address', v_address_id::text, v_payload, v_deleted_at);

  if tg_op = 'DELETE' then return old; else return new; end if;
end;
$$;

revoke all on function private.capture_profile_address_sync_change()
  from public, anon, authenticated;

drop trigger if exists capture_profile_address_sync_change on public.addresses;
create trigger capture_profile_address_sync_change
  after insert or update or delete on public.addresses
  for each row execute function private.capture_profile_address_sync_change();

-- Realtime is only a wake-up signal; the durable sequence feed remains the
-- recovery source. Add the feed table to the publication idempotently.
do $$
begin
  if exists (
    select 1 from pg_catalog.pg_publication
    where pubname = 'supabase_realtime'
  ) and not exists (
    select 1 from pg_catalog.pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'user_sync_changes'
  ) then
    execute 'alter publication supabase_realtime add table public.user_sync_changes';
  end if;
end;
$$;
