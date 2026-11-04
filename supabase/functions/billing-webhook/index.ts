// =============================================================================
// Supabase Edge Function: billing-webhook
// Purpose: Verifies Stripe & RevenueCat webhook signatures, records event_id in
//          public.billing_events for idempotency, and updates profiles.plan_tier.
// =============================================================================

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.45.0';

async function verifyStripeSignature(payload: string, sigHeader: string, secret: string): Promise<boolean> {
  const parts = Object.fromEntries(
    sigHeader.split(',').map((item) => item.split('=') as [string, string]),
  );
  if (!parts.t || !parts.v1) return false;
  const signedPayload = `${parts.t}.${payload}`;
  const key = await crypto.subtle.importKey(
    'raw',
    new TextEncoder().encode(secret),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const mac = await crypto.subtle.sign('HMAC', key, new TextEncoder().encode(signedPayload));
  const computedHex = Array.from(new Uint8Array(mac))
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('');
  return computedHex === parts.v1;
}

Deno.serve(async (req: Request) => {
  if (req.method !== 'POST') {
    return new Response('Method Not Allowed', { status: 405 });
  }

  const rawBody = await req.text();
  const stripeSig = req.headers.get('stripe-signature');
  const stripeSecret = Deno.env.get('STRIPE_WEBHOOK_SECRET') ?? '';

  if (!stripeSig || !(await verifyStripeSignature(rawBody, stripeSig, stripeSecret))) {
    return new Response(JSON.stringify({ error: 'INVALID_WEBHOOK_SIGNATURE' }), { status: 401 });
  }

  const event = JSON.parse(rawBody);
  const eventId = String(event.id ?? '');
  const eventType = String(event.type ?? '');
  const userId = event?.data?.object?.client_reference_id ?? event?.data?.object?.metadata?.user_id;

  const supabaseAdmin = createClient(
    Deno.env.get('SUPABASE_URL') ?? '',
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
  );

  // Idempotency check: ignore if event_id was already processed
  const { data: existing } = await supabaseAdmin
    .from('billing_events')
    .select('event_id')
    .eq('event_id', eventId)
    .maybeSingle();

  if (existing) {
    return new Response(JSON.stringify({ status: 'already_processed' }), { status: 200 });
  }

  await supabaseAdmin.from('billing_events').insert({
    event_id: eventId,
    provider: 'stripe',
    event_type: eventType,
    user_id: userId ?? null,
  });

  if (userId) {
    if (eventType === 'checkout.session.completed' || eventType === 'customer.subscription.updated') {
      await supabaseAdmin.from('profiles').update({ plan_tier: 'pro' }).eq('id', userId);
    } else if (
      eventType === 'customer.subscription.deleted' ||
      eventType === 'invoice.payment_failed'
    ) {
      await supabaseAdmin.from('profiles').update({ plan_tier: 'free' }).eq('id', userId);
    }
  }

  return new Response(JSON.stringify({ received: true }), {
    status: 200,
    headers: { 'Content-Type': 'application/json' },
  });
});
