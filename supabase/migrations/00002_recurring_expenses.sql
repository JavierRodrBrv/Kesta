-- =============================================================================
-- Migration 00002: Recurring Monthly Expenses Support (Additive & Backwards-Compatible)
-- Project: Kesta (output/SmartTickets/)
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Additive recurring columns on public.receipts (100% backwards-compatible)
-- -----------------------------------------------------------------------------
alter table public.receipts
  add column if not exists is_recurring boolean not null default false,
  add column if not exists recurring_series_id text,
  add column if not exists recurring_day smallint,
  add column if not exists is_recurring_active boolean not null default false;

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'receipts_recurring_day_chk'
      and conrelid = 'public.receipts'::regclass
  ) then
    alter table public.receipts
      add constraint receipts_recurring_day_chk
      check (recurring_day is null or (recurring_day between 1 and 31));
  end if;
end $$;

-- Partial index for fast lookup of recurring series per user
create index if not exists idx_receipts_user_recurring
  on public.receipts (user_id, recurring_series_id)
  where is_recurring = true;

-- -----------------------------------------------------------------------------
-- 2. Backwards-compatible RPC upgrade: public.save_verified_receipt
-- Drop older overload signatures (9-arg & 12-arg) so PostgREST resolves calls
-- unambiguously for both v1.0.0 clients and v1.1.0+ clients.
-- -----------------------------------------------------------------------------
drop function if exists public.save_verified_receipt(
  text, date, uuid, text, integer, jsonb, text, boolean, jsonb
);

drop function if exists public.save_verified_receipt(
  text, date, uuid, text, integer, jsonb, text, boolean, jsonb, text, text, uuid
);

create or replace function public.save_verified_receipt(
  p_merchant_name text,
  p_purchase_date date,
  p_category_id uuid,
  p_currency text,
  p_total_cents integer,
  p_tax_breakdown jsonb,
  p_receipt_fingerprint text,
  p_is_deductible boolean,
  p_items jsonb,
  p_image_storage_path text default null,
  p_category_slug text default null,
  p_receipt_id uuid default null,
  p_is_recurring boolean default false,
  p_recurring_series_id text default null,
  p_recurring_day smallint default null,
  p_is_recurring_active boolean default false
)
returns jsonb
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_category_id uuid := p_category_id;
  v_resolved_slug text;
  v_store_id uuid;
  v_receipt_id uuid;
  v_existing_receipt_id uuid;
  v_is_update boolean := false;
  v_norm_merchant text := lower(trim(p_merchant_name));
  v_fingerprint text := nullif(trim(coalesce(p_receipt_fingerprint, '')), '');
  v_is_recurring boolean := coalesce(p_is_recurring, false);
  v_recurring_series_id text := nullif(trim(coalesce(p_recurring_series_id, '')), '');
  v_recurring_day smallint;
  v_is_recurring_active boolean;
  v_item jsonb;
  v_idx integer := 0;
  v_catalog_id uuid;
  v_norm_item text;
  v_unit_cents integer;
begin
  if v_user_id is null then
    raise exception 'UNAUTHENTICATED';
  end if;

  if jsonb_array_length(coalesce(p_items, '[]'::jsonb)) = 0 then
    raise exception 'EMPTY_RECEIPT_ITEMS';
  end if;

  -- Normalize recurring metadata
  v_recurring_day := case
    when p_recurring_day is not null and p_recurring_day between 1 and 31 then p_recurring_day
    when v_is_recurring then extract(day from p_purchase_date)::smallint
    else null
  end;

  v_is_recurring_active := case
    when v_is_recurring then coalesce(p_is_recurring_active, false)
    else false
  end;

  -- Resolve category_id from canonical category slug when not explicitly supplied
  if v_category_id is null and nullif(trim(coalesce(p_category_slug, '')), '') is not null then
    v_resolved_slug := case lower(trim(p_category_slug))
      when 'supermarket' then 'supermarket'
      when 'restaurant' then 'restaurant'
      when 'shopping' then 'shopping'
      when 'fuel' then 'fuel'
      when 'health' then 'health'
      when 'services' then 'services'
      when 'other' then 'other'
      when 'transport' then 'fuel'
      when 'entertainment' then 'other'
      else 'other'
    end;

    select c.id
    into v_category_id
    from public.categories c
    where c.slug = v_resolved_slug
      and (c.user_id = v_user_id or c.is_system = true)
    order by (c.user_id = v_user_id) desc
    limit 1;
  end if;

  -- Check if we are updating an existing receipt (by explicit UUID or idempotent fingerprint)
  if p_receipt_id is not null then
    select r.id
    into v_existing_receipt_id
    from public.receipts r
    where r.id = p_receipt_id
      and r.user_id = v_user_id
    limit 1;
  end if;

  if v_existing_receipt_id is null and v_fingerprint is not null then
    select r.id
    into v_existing_receipt_id
    from public.receipts r
    where r.user_id = v_user_id
      and r.receipt_fingerprint = v_fingerprint
    limit 1;
  end if;

  v_is_update := v_existing_receipt_id is not null;

  -- 1. Upsert store (only increment visit_count/total_spent_cents on fresh inserts)
  insert into public.stores (
    user_id, category_id, raw_name, normalized_name, visit_count, total_spent_cents, currency
  )
  values (
    v_user_id, v_category_id, trim(p_merchant_name), v_norm_merchant, 1, p_total_cents, p_currency
  )
  on conflict (user_id, normalized_name) do update
    set category_id = coalesce(excluded.category_id, public.stores.category_id),
        visit_count = case
          when v_is_update then public.stores.visit_count
          else public.stores.visit_count + 1
        end,
        total_spent_cents = case
          when v_is_update then public.stores.total_spent_cents
          else public.stores.total_spent_cents + excluded.total_spent_cents
        end,
        updated_at = now()
  returning id into v_store_id;

  -- 2. Update existing receipt or insert new one (idempotent via idx_receipts_user_fingerprint)
  if v_is_update then
    update public.receipts
    set store_id = v_store_id,
        category_id = coalesce(v_category_id, category_id),
        merchant_name = trim(p_merchant_name),
        purchase_date = p_purchase_date,
        total_cents = p_total_cents,
        currency = p_currency,
        tax_breakdown = coalesce(p_tax_breakdown, '[]'::jsonb),
        is_deductible = coalesce(p_is_deductible, false),
        image_storage_path = coalesce(p_image_storage_path, image_storage_path),
        is_recurring = v_is_recurring,
        recurring_series_id = v_recurring_series_id,
        recurring_day = v_recurring_day,
        is_recurring_active = v_is_recurring_active,
        receipt_fingerprint = case
          when v_fingerprint is not null and not exists (
            select 1
            from public.receipts other_r
            where other_r.user_id = v_user_id
              and other_r.receipt_fingerprint = v_fingerprint
              and other_r.id <> v_existing_receipt_id
          ) then v_fingerprint
          else receipt_fingerprint
        end,
        synced_at = now(),
        updated_at = now()
    where id = v_existing_receipt_id
      and user_id = v_user_id
    returning id into v_receipt_id;
  else
    insert into public.receipts (
      user_id, store_id, category_id, merchant_name, purchase_date,
      total_cents, currency, tax_breakdown, receipt_fingerprint,
      is_deductible, image_storage_path,
      is_recurring, recurring_series_id, recurring_day, is_recurring_active,
      status
    )
    values (
      v_user_id, v_store_id, v_category_id, trim(p_merchant_name), p_purchase_date,
      p_total_cents, p_currency, coalesce(p_tax_breakdown, '[]'::jsonb), v_fingerprint,
      coalesce(p_is_deductible, false), p_image_storage_path,
      v_is_recurring, v_recurring_series_id, v_recurring_day, v_is_recurring_active,
      'confirmed'
    )
    on conflict (user_id, receipt_fingerprint)
      where receipt_fingerprint is not null
    do update set
      store_id = excluded.store_id,
      category_id = coalesce(excluded.category_id, public.receipts.category_id),
      merchant_name = excluded.merchant_name,
      purchase_date = excluded.purchase_date,
      total_cents = excluded.total_cents,
      currency = excluded.currency,
      tax_breakdown = excluded.tax_breakdown,
      is_deductible = excluded.is_deductible,
      image_storage_path = coalesce(excluded.image_storage_path, public.receipts.image_storage_path),
      is_recurring = excluded.is_recurring,
      recurring_series_id = excluded.recurring_series_id,
      recurring_day = excluded.recurring_day,
      is_recurring_active = excluded.is_recurring_active,
      synced_at = now(),
      updated_at = now()
    returning id into v_receipt_id;
  end if;

  -- 3. Replace line items and upsert product_catalog price history
  delete from public.receipt_items
  where receipt_id = v_receipt_id
    and user_id = v_user_id;

  for v_item in select * from jsonb_array_elements(p_items)
  loop
    v_idx := v_idx + 1;
    v_norm_item := lower(trim(coalesce(v_item->>'normalized_name', v_item->>'raw_name', 'item')));
    v_unit_cents := coalesce((v_item->>'unit_price_cents')::integer, 0);

    insert into public.product_catalog (
      user_id, category_id, canonical_name, normalized_key,
      last_seen_price_cents, lowest_seen_price_cents, highest_seen_price_cents,
      lowest_price_store_id, currency, last_purchased_at
    )
    values (
      v_user_id, v_category_id, initcap(v_norm_item), v_norm_item,
      v_unit_cents, v_unit_cents, v_unit_cents,
      v_store_id, p_currency, now()
    )
    on conflict (user_id, normalized_key) do update
      set last_seen_price_cents = excluded.last_seen_price_cents,
          lowest_seen_price_cents = least(public.product_catalog.lowest_seen_price_cents, excluded.lowest_seen_price_cents),
          highest_seen_price_cents = greatest(public.product_catalog.highest_seen_price_cents, excluded.highest_seen_price_cents),
          lowest_price_store_id = case
            when excluded.lowest_seen_price_cents <= public.product_catalog.lowest_seen_price_cents
              then v_store_id
            else public.product_catalog.lowest_price_store_id
          end,
          last_purchased_at = now(),
          updated_at = now()
    returning id into v_catalog_id;

    insert into public.receipt_items (
      receipt_id, user_id, product_catalog_id, line_index,
      raw_name, normalized_name, quantity, unit_price_cents,
      weight_kg, price_per_kg_cents, total_price_cents, currency
    )
    values (
      v_receipt_id, v_user_id, v_catalog_id, v_idx,
      coalesce(v_item->>'raw_name', 'Producto'),
      v_norm_item,
      coalesce((v_item->>'quantity')::numeric, 1),
      v_unit_cents,
      coalesce((v_item->>'weight_kg')::numeric, 0),
      coalesce((v_item->>'price_per_kg_cents')::integer, 0),
      coalesce((v_item->>'total_price_cents')::integer, v_unit_cents),
      p_currency
    );
  end loop;

  -- 4. Increment user's monthly scan counter only on new inserts
  if not v_is_update then
    update public.profiles
    set monthly_scan_count = monthly_scan_count + 1
    where id = v_user_id;
  end if;

  return jsonb_build_object(
    'receipt_id', v_receipt_id,
    'store_id', v_store_id
  );
end;
$$;
