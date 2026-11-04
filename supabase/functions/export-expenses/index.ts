// =============================================================================
// Supabase Edge Function: export-expenses
// Purpose: Generates a UTF-8 BOM CSV of the user's receipts for accountants
//          and optionally emails it via Resend.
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

  const supabase = createClient(
    Deno.env.get('SUPABASE_URL') ?? '',
    Deno.env.get('SUPABASE_ANON_KEY') ?? '',
    { global: { headers: { Authorization: authHeader } } },
  );

  const { data: userData, error: authErr } = await supabase.auth.getUser();
  if (authErr || !userData?.user) {
    return new Response(JSON.stringify({ error: 'INVALID_TOKEN' }), { status: 401 });
  }

  const body = await req.json().catch(() => ({}));
  let query = supabase
    .from('receipts')
    .select('purchase_date, merchant_name, is_deductible, total_cents, currency, tax_breakdown')
    .eq('user_id', userData.user.id)
    .order('purchase_date', { ascending: false });

  if (body.deductible_only === true) {
    query = query.eq('is_deductible', true);
  }
  if (body.date_from) {
    query = query.gte('purchase_date', String(body.date_from));
  }
  if (body.date_to) {
    query = query.lte('purchase_date', String(body.date_to));
  }

  const { data: rows, error } = await query;
  if (error) {
    return new Response(JSON.stringify({ error: 'DB_QUERY_FAILED' }), { status: 500 });
  }

  const lines = ['\uFEFFFecha,Comercio,Deducible,Base_EUR,IVA_EUR,Total_EUR'];
  for (const r of rows ?? []) {
    const breakdown = Array.isArray(r.tax_breakdown) ? r.tax_breakdown : [];
    const vatCents = breakdown.reduce((acc: number, t: { vat_cents?: number }) => acc + (t.vat_cents ?? 0), 0);
    const netCents = r.total_cents - vatCents;
    const escapedMerchant = String(r.merchant_name).replace(/"/g, '""');
    lines.push(
      `${r.purchase_date},"${escapedMerchant}",${r.is_deductible ? 'SI' : 'NO'},` +
        `${(netCents / 100).toFixed(2)},${(vatCents / 100).toFixed(2)},${(r.total_cents / 100).toFixed(2)}`,
    );
  }

  const csvContent = lines.join('\n');

  // Optional Resend email delivery if requested by user
  const resendKey = Deno.env.get('RESEND_API_KEY');
  const fromEmail = Deno.env.get('RESEND_FROM_EMAIL');
  if (body.send_email === true && resendKey && fromEmail && userData.user.email) {
    await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${resendKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        from: fromEmail,
        to: [userData.user.email],
        subject: 'Informe contable de gastos (CSV)',
        text: 'Adjuntamos el listado de gastos exportado desde tu cuenta.',
        attachments: [
          {
            filename: 'gastos_exportados.csv',
            content: btoa(unescape(encodeURIComponent(csvContent))),
          },
        ],
      }),
    });
  }

  return new Response(csvContent, {
    status: 200,
    headers: {
      'Content-Type': 'text/csv; charset=utf-8',
      'Content-Disposition': 'attachment; filename="gastos.csv"',
    },
  });
});
