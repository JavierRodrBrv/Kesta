// =============================================================================
// Supabase Edge Function: delete-account
// Purpose: Apple App Store & GDPR permanent account deletion.
//          Purges user files in Storage bucket 'receipt-images' and deletes the
//          auth.users record (which cascades across all 7 public tables).
// =============================================================================

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.45.0';

Deno.serve(async (req: Request) => {
  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'METHOD_NOT_ALLOWED' }), { status: 405 });
  }

  const authHeader = req.headers.get('Authorization');
  if (!authHeader) {
    return new Response(JSON.stringify({ error: 'UNAUTHORIZED' }), { status: 401 });
  }

  const body = await req.json().catch(() => ({}));
  if (body.confirm !== 'DELETE') {
    return new Response(JSON.stringify({ error: 'CONFIRMATION_REQUIRED' }), { status: 400 });
  }

  const supabaseUser = createClient(
    Deno.env.get('SUPABASE_URL') ?? '',
    Deno.env.get('SUPABASE_ANON_KEY') ?? '',
    { global: { headers: { Authorization: authHeader } } },
  );

  const { data: userData, error: authErr } = await supabaseUser.auth.getUser();
  if (authErr || !userData?.user) {
    return new Response(JSON.stringify({ error: 'INVALID_TOKEN' }), { status: 401 });
  }

  const userId = userData.user.id;

  // Service role client required to delete auth.users record and purge storage
  const supabaseAdmin = createClient(
    Deno.env.get('SUPABASE_URL') ?? '',
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
  );

  // 1. Delete user's folder in Storage bucket 'receipt-images'
  const { data: files } = await supabaseAdmin.storage.from('receipt-images').list(userId);
  if (files && files.length > 0) {
    const paths = files.map((f: { name: string }) => `${userId}/${f.name}`);
    await supabaseAdmin.storage.from('receipt-images').remove(paths);
  }

  // 2. Delete user from auth.users (triggers ON DELETE CASCADE on profiles, receipts, etc.)
  const { error: deleteErr } = await supabaseAdmin.auth.admin.deleteUser(userId);
  if (deleteErr) {
    return new Response(JSON.stringify({ error: 'ACCOUNT_DELETION_FAILED' }), { status: 500 });
  }

  return new Response(JSON.stringify({ deleted: true }), {
    status: 200,
    headers: { 'Content-Type': 'application/json' },
  });
});
