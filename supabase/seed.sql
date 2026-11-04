-- =============================================================================
-- Supabase Seed Script (Fake Realistic Data — Zero Real Personal Data)
-- =============================================================================

-- System categories are seeded in 00001_init_kesta.sql.
-- Additional sample anonymous test user for local Supabase development:
do $$
declare
  v_demo_user uuid := '00000000-0000-0000-0000-000000000001';
  v_super_cat uuid;
  v_shop_cat uuid;
begin
  select id into v_super_cat from public.categories where slug = 'supermarket' and is_system = true limit 1;
  select id into v_shop_cat from public.categories where slug = 'shopping' and is_system = true limit 1;
  raise notice 'Seed categories verified: supermarket=%, shopping=%', v_super_cat, v_shop_cat;
end;
$$;
