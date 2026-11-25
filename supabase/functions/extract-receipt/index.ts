// =============================================================================
// Supabase Edge Function: extract-receipt
// Purpose: Ephemeral AI OCR receipt extraction with SHA-256 Cache & High-Availability Cascade
// Privacy: Never sends user email, name, or user_id to AI providers.
// =============================================================================

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.45.0';

const MAX_IMAGE_BASE64_LENGTH = 8_000_000; // ~6 MB max payload
const PRIMARY_TIMEOUT_MS = 30000; // 30s timeout por intento (permite generar tickets largos de 30+ items)

interface ExtractRequest {
  image_base64: string;
  image_hash?: string;
  mime_type?: string;
  locale?: 'es' | 'en';
  currency_hint?: string;
  gemini_api_key?: string;
}

const RECEIPT_JSON_SCHEMA = {
  type: 'object',
  properties: {
    merchant_name: { type: 'string' },
    purchase_date: { type: 'string', description: 'YYYY-MM-DD' },
    currency: { type: 'string', description: 'ISO-4217 e.g. EUR' },
    category_slug: {
      type: 'string',
      enum: ['supermarket', 'restaurant', 'fuel', 'shopping', 'health', 'services', 'other'],
    },
    total_cents: { type: 'integer' },
    tax_breakdown: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          rate_percent: { type: 'integer' },
          net_cents: { type: 'integer' },
          vat_cents: { type: 'integer' },
          gross_cents: { type: 'integer' },
        },
        required: ['rate_percent', 'net_cents', 'vat_cents', 'gross_cents'],
      },
    },
    items: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          raw_name: { type: 'string' },
          normalized_name: { type: 'string' },
          quantity: { type: 'number' },
          unit_price_cents: { type: 'integer' },
          weight_kg: { type: 'number' },
          price_per_kg_cents: { type: 'integer' },
          total_price_cents: { type: 'integer' },
        },
        required: [
          'raw_name',
          'total_price_cents',
        ],
      },
    },
  },
  required: ['merchant_name', 'purchase_date', 'currency', 'category_slug', 'total_cents', 'items'],
};

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

async function callGeminiCascade(
  base64Data: string,
  mimeType: string,
  locale: string,
  clientApiKey?: string,
) {
  const apiKey =
    clientApiKey ||
    Deno.env.get('GEMINI_API_KEY');
  if (!apiKey) throw new Error('GEMINI_API_KEY_MISSING: Configura GEMINI_API_KEY en Supabase Secrets o pásala en la petición.');

  // Cascada de modelos optimizada para Free Tier de Google (activos y verificados):
  // 1. gemini-flash-lite-latest (latencia ~1s, respuesta ultrarrápida, cuota Free generosa)
  // 2. gemini-3.5-flash (máxima precisión multimodal para tickets largos o arrugados)
  // 3. gemini-3.5-flash-lite (respaldo de conmutación ante picos de demanda 503)
  const models = [
    'gemini-flash-lite-latest',
    'gemini-3.5-flash',
    'gemini-3.5-flash-lite',
  ];
  let lastErr: unknown;

  const systemInstruction = `
Eres un extractor experto de tickets y facturas de supermercado (España/LATAM).
Tu objetivo es extraer con máxima precisión el comercio, la fecha, los productos y el importe total.

REGLAS CRÍTICAS DE EXTRACCIÓN:
1. IGNORA EL RUIDO DE CABECERA: CIF, NIF, razón social, dirección física, código postal, teléfono, número de caja, cajero, hora exacta, número de factura o transacción.
2. IGNORA EL PIE DE PÁGINA: Autorizaciones de tarjeta de crédito (Visa, Mastercard, contactless), datos de TPV, políticas de devolución, puntos de fidelidad, cupones promocionales y códigos de barras.
3. CONCÉNTRATE ÚNICAMENTE EN:
   - merchant_name: Nombre comercial claro (ej. Mercadona, Lidl, Carrefour, Día, Alcampo, Aldi, etc.).
   - purchase_date: Fecha de compra en formato YYYY-MM-DD.
   - items: Lista de productos individuales con su precio en céntimos enteros (ej. 1,50 € = 150). Si una línea es por peso (ej. "1,635 kg 1,15 €/kg 1,88"), rellena SIEMPRE weight_kg (1.635), price_per_kg_cents (115) y total_price_cents (188). Si es por unidades (ej. 2 x 1,50 €), rellena quantity, unit_price_cents y total_price_cents. Si no se especifica cantidad, quantity = 1 y unit_price_cents = total_price_cents.
   - total_cents: Importe total final pagado en céntimos enteros (debe cuadrar con la suma de las líneas o el total impreso).
   - tax_breakdown: Desglose de IVA si aparece en la tabla fiscal (4%, 10%, 21%).
4. Si el ticket está doblado o arrugado, lee todas las líneas que sean visibles y deduce el comercio y total con exactitud.
Idioma de salida: ${locale}.
`.trim();

  for (const model of models) {
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), PRIMARY_TIMEOUT_MS);

    try {
      console.log(`[Gemini-Cascade] Probando modelo: ${model}...`);
      const resp = await fetch(
        `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${apiKey}`,
        {
          method: 'POST',
          signal: controller.signal,
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            contents: [
              {
                parts: [
                  { text: systemInstruction },
                  { inline_data: { mime_type: mimeType, data: base64Data } },
                ],
              },
            ],
            generationConfig: {
              responseMimeType: 'application/json',
              responseSchema: RECEIPT_JSON_SCHEMA,
              temperature: 0.1,
            },
          }),
        },
      );
      if (!resp.ok) {
        const errorText = await resp.text().catch(() => '');
        throw new Error(`GEMINI_HTTP_${resp.status} (${model}): ${errorText.substring(0, 100)}`);
      }
      const data = await resp.json();
      const rawJson = data?.candidates?.[0]?.content?.parts?.[0]?.text;
      if (!rawJson) throw new Error(`EMPTY_GEMINI_RESPONSE (${model})`);

      let cleanJson = rawJson.trim();
      if (cleanJson.startsWith('```json')) cleanJson = cleanJson.slice(7);
      else if (cleanJson.startsWith('```')) cleanJson = cleanJson.slice(3);
      if (cleanJson.endsWith('```')) cleanJson = cleanJson.slice(0, -3);
      cleanJson = cleanJson.trim();

      const parsed = JSON.parse(cleanJson);
      console.log(`[Gemini-Cascade] Extracción exitosa con modelo: ${model}`);
      return { parsed, provider: `google_${model}` };
    } catch (e) {
      console.warn(`[Gemini-Cascade] Modelo ${model} falló: ${e}`);
      lastErr = e;
      await new Promise((resolve) => setTimeout(resolve, 350));
    } finally {
      clearTimeout(timer);
    }
  }

  throw lastErr ?? new Error('ALL_GEMINI_MODELS_FAILED');
}

async function callOpenAiFallback(base64Data: string, mimeType: string, locale: string) {
  const apiKey = Deno.env.get('OPENAI_API_KEY');
  const model = Deno.env.get('OPENAI_MODEL') ?? 'gpt-4o-mini';
  if (!apiKey) return null; // No configurado: retorno nulo limpio sin provocar fallo

  const resp = await fetch('https://api.openai.com/v1/chat/completions', {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${apiKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      model,
      temperature: 0.1,
      response_format: {
        type: 'json_schema',
        json_schema: { name: 'receipt_extraction', strict: true, schema: RECEIPT_JSON_SCHEMA },
      },
      messages: [
        {
          role: 'user',
          content: [
            {
              type: 'text',
              text: `Extract receipt data into integer cents. Locale: ${locale}.`,
            },
            {
              type: 'image_url',
              image_url: { url: `data:${mimeType};base64,${base64Data}` },
            },
          ],
        },
      ],
    }),
  });
  if (!resp.ok) throw new Error(`OPENAI_HTTP_${resp.status}`);
  const data = await resp.json();
  const content = data?.choices?.[0]?.message?.content;
  return { parsed: JSON.parse(content), provider: 'openai_gpt4o_mini' as const };
}

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'METHOD_NOT_ALLOWED' }), {
      status: 405,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const authHeader = req.headers.get('Authorization') ?? req.headers.get('apikey');
  if (!authHeader) {
    return new Response(JSON.stringify({ error: 'UNAUTHORIZED' }), {
      status: 401,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const adminClient = createClient(
    Deno.env.get('SUPABASE_URL') ?? '',
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? Deno.env.get('SUPABASE_ANON_KEY') ?? '',
  );

  const body = (await req.json()) as ExtractRequest;
  if (!body?.image_base64 || body.image_base64.length > MAX_IMAGE_BASE64_LENGTH) {
    return new Response(JSON.stringify({ error: 'INVALID_OR_OVERSIZED_IMAGE' }), {
      status: 400,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  // --- B. Deduplicacion por Huella Criptografica SHA-256 (Cache Coste $0) ---
  if (body.image_hash && body.image_hash.length >= 16) {
    try {
      const { data: cached, error: cacheLookupErr } = await adminClient
        .from('receipt_scans_cache')
        .select('extracted_data, ai_provider')
        .eq('image_hash', body.image_hash)
        .maybeSingle();

      if (!cacheLookupErr && cached?.extracted_data) {
        console.log(`[Cache-Hit] Retornando extraccion desde cache SHA-256: ${body.image_hash}`);
        return new Response(
          JSON.stringify({
            ...cached.extracted_data,
            ai_provider_used: `cache_hit_0_cost (${cached.ai_provider})`,
            cached: true,
          }),
          { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
        );
      }
    } catch (cacheLookupErr) {
      console.warn(`[Cache] Error al consultar cache: ${cacheLookupErr}`);
    }
  }

  const mimeType = body.mime_type ?? 'image/jpeg';
  if (!['image/jpeg', 'image/png', 'image/webp', 'application/pdf'].includes(mimeType)) {
    return new Response(JSON.stringify({ error: 'UNSUPPORTED_MIME_TYPE' }), {
      status: 415,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const locale = body.locale === 'en' ? 'en' : 'es';

  // --- D. Cascada de Modelos de Respaldo ---
  let extraction;
  try {
    extraction = await callGeminiCascade(
      body.image_base64,
      mimeType,
      locale,
      body.gemini_api_key,
    );
  } catch (primaryErr) {
    const openAiRes = await callOpenAiFallback(body.image_base64, mimeType, locale).catch(() => null);
    if (openAiRes) {
      extraction = openAiRes;
    } else {
      return new Response(
        JSON.stringify({
          error: 'AI_EXTRACTION_FAILED',
          message: 'No se pudo leer el ticket con la nitidez requerida o los modelos están saturados. Acércate a los productos y reintenta.',
          details: String(primaryErr),
        }),
        { status: 422, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }
  }

  // Guardar en cache SHA-256 para futuras consultas identicas (Coste $0)
  if (body.image_hash && body.image_hash.length >= 16) {
    try {
      const { error: upsertErr } = await adminClient.from('receipt_scans_cache').upsert(
        {
          image_hash: body.image_hash,
          extracted_data: extraction.parsed,
          ai_provider: extraction.provider,
        },
        { onConflict: 'image_hash' },
      );
      if (upsertErr) {
        console.warn(`[Cache] Error al guardar en cache: ${JSON.stringify(upsertErr)}`);
      } else {
        console.log(`[Cache-Saved] Huella SHA-256 guardada: ${body.image_hash}`);
      }
    } catch (cacheSaveErr) {
      console.warn(`[Cache] Excepcion al guardar en cache: ${cacheSaveErr}`);
    }
  }

  return new Response(
    JSON.stringify({
      ...extraction.parsed,
      ai_provider_used: extraction.provider,
      cached: false,
    }),
    { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
  );
});
