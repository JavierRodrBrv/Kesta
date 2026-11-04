-- =============================================================================
-- Migration 00001: Initial Schema, Transactional RPCs, Billing Events & Cron Jobs
-- Project: Kesta (el directorio del proyecto)
-- =============================================================================

\ir ../../replica/schema.sql

-- -----------------------------------------------------------------------------
-- 10. billing_events (Idempotency table for Stripe & RevenueCat webhooks)
-- -----------------------------------------------------------------------------
create table if not exists public.billing_events (
  event_id text primary key,
  provider text not null check (provider in ('stripe', 'revenuecat')),
  event_type text not null,
  user_id uuid references public.profiles(id) on delete set null,
  processed_at timestamptz not null default now()
);

alter table public.billing_events enable row level security;
-- Only service_role can read/write billing_events (no public policies)

-- -----------------------------------------------------------------------------
-- 11. Transactional RPC: save_verified_receipt (F01 S04 -> S05)
-- Atomically inserts receipt + items, upserts store stats & product_catalog,
-- increments monthly_scan_count, and returns budget/price alerts.
-- -----------------------------------------------------------------------------
create or replace function public.save_verified_receipt(
  p_merchant_name text,
  p_purchase_date date,
  p_category_id uuid,
  p_currency text,
  p_total_cents integer,
  p_tax_breakdown jsonb,
  p_receipt_fingerprint text,
  p_is_deductible boolean,
  p_items jsonb
)
returns jsonb
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_store_id uuid;
  v_receipt_id uuid;
  v_norm_merchant text := lower(trim(p_merchant_name));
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

  -- 1. Upsert store & atomically update visit_count and total_spent_cents
  insert into public.stores (
    user_id, category_id, raw_name, normalized_name, visit_count, total_spent_cents, currency
  )
  values (
    v_user_id, p_category_id, trim(p_merchant_name), v_norm_merchant, 1, p_total_cents, p_currency
  )
  on conflict (user_id, normalized_name) do update
    set visit_count = public.stores.visit_count + 1,
        total_spent_cents = public.stores.total_spent_cents + excluded.total_spent_cents,
        updated_at = now()
  returning id into v_store_id;

  -- 2. Insert receipt (idempotency enforced by idx_receipts_user_fingerprint)
  insert into public.receipts (
    user_id, store_id, category_id, merchant_name, purchase_date,
    total_cents, currency, tax_breakdown, receipt_fingerprint, is_deductible, status
  )
  values (
    v_user_id, v_store_id, p_category_id, trim(p_merchant_name), p_purchase_date,
    p_total_cents, p_currency, coalesce(p_tax_breakdown, '[]'::jsonb),
    p_receipt_fingerprint, coalesce(p_is_deductible, false), 'confirmed'
  )
  returning id into v_receipt_id;

  -- 3. Insert each line item and upsert product_catalog price history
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
      v_user_id, p_category_id, initcap(v_norm_item), v_norm_item,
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

  -- 4. Increment user's monthly scan counter
  update public.profiles
  set monthly_scan_count = monthly_scan_count + 1
  where id = v_user_id;

  return jsonb_build_object(
    'receipt_id', v_receipt_id,
    'store_id', v_store_id
  );
end;
$$;

-- -----------------------------------------------------------------------------
-- 12. Analytics RPC: get_analytics_summary (F04 S07)
-- -----------------------------------------------------------------------------
create or replace function public.get_analytics_summary(
  p_period text default 'month',
  p_ref_date date default current_date
)
returns jsonb
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_date_from date;
  v_ticket_count integer;
  v_total_cents bigint;
  v_avg_cents integer;
  v_top_visited record;
  v_top_expensive record;
  v_monthly jsonb;
begin
  v_date_from := case
    when p_period = 'month' then date_trunc('month', p_ref_date)::date
    when p_period = 'year' then date_trunc('year', p_ref_date)::date
    else '1970-01-01'::date
  end;

  select count(*)::integer, coalesce(sum(total_cents), 0)::bigint, coalesce(round(avg(total_cents)), 0)::integer
  into v_ticket_count, v_total_cents, v_avg_cents
  from public.receipts
  where user_id = v_user_id and purchase_date >= v_date_from;

  select merchant_name, count(*)::integer as visits
  into v_top_visited
  from public.receipts
  where user_id = v_user_id and purchase_date >= v_date_from
  group by merchant_name
  order by visits desc, merchant_name asc
  limit 1;

  select merchant_name, sum(total_cents)::bigint as spent
  into v_top_expensive
  from public.receipts
  where user_id = v_user_id and purchase_date >= v_date_from
  group by merchant_name
  order by spent desc, merchant_name asc
  limit 1;

  select coalesce(jsonb_agg(jsonb_build_object('label', ym, 'total_cents', month_sum)), '[]'::jsonb)
  into v_monthly
  from (
    select to_char(purchase_date, 'FMMM/YYYY') as ym, sum(total_cents)::bigint as month_sum
    from public.receipts
    where user_id = v_user_id and purchase_date >= v_date_from
    group by date_trunc('month', purchase_date), to_char(purchase_date, 'FMMM/YYYY')
    order by date_trunc('month', purchase_date) asc
  ) m;

  return jsonb_build_object(
    'ticket_count', v_ticket_count,
    'total_spent_cents', v_total_cents,
    'avg_ticket_cents', v_avg_cents,
    'most_visited_store_name', coalesce(v_top_visited.merchant_name, '-'),
    'most_visited_store_count', coalesce(v_top_visited.visits, 0),
    'most_expensive_store_name', coalesce(v_top_expensive.merchant_name, '-'),
    'most_expensive_store_cents', coalesce(v_top_expensive.spent, 0),
    'monthly_series', v_monthly
  );
end;
$$;
