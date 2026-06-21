// Pauz — ai-summary edge function
//
// Summarises a user's deep-work day from their snapshots, in their locale, via
// the Claude API. The Claude key lives in Supabase secrets (ANTHROPIC_API_KEY)
// and is never exposed to the client. RLS is enforced by forwarding the
// caller's JWT to the Supabase client, so a user only ever sees their own rows.
//
// Request:  { "date": "YYYY-MM-DD", "locale": "en" }
// Response: { "summary": string, "focusTime": number /* minutes */, "interruptCount": number }

import { createClient } from 'jsr:@supabase/supabase-js@2';

const ANTHROPIC_API_URL = 'https://api.anthropic.com/v1/messages';
const MODEL = 'claude-haiku-4-5'; // cost-efficient; free in MVP

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
};

interface SnapshotRow {
  task: string;
  progress: string | null;
  next_step: string | null;
  tags: string[] | null;
  status: string | null;
  created_at: string;
  resumed_at: string | null;
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: cors });
  }

  try {
    const authHeader = req.headers.get('Authorization');
    if (!authHeader) {
      return json({ error: 'missing authorization' }, 401);
    }

    const { date, locale } = await req.json().catch(() => ({}));
    if (typeof date !== 'string') {
      return json({ error: 'date is required (YYYY-MM-DD)' }, 400);
    }
    const lang = typeof locale === 'string' && locale.length > 0 ? locale : 'en';

    // RLS-scoped client: forwards the caller's JWT, so queries only return the
    // caller's own snapshots.
    const supabase = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_ANON_KEY')!,
      { global: { headers: { Authorization: authHeader } } },
    );

    const { data: userData, error: userErr } = await supabase.auth.getUser();
    if (userErr || !userData.user) {
      return json({ error: 'invalid session' }, 401);
    }

    const start = `${date}T00:00:00`;
    const end = `${date}T23:59:59.999`;
    const { data, error } = await supabase
      .from('snapshots')
      .select('task, progress, next_step, tags, status, created_at, resumed_at')
      .gte('created_at', start)
      .lte('created_at', end)
      .order('created_at', { ascending: true });

    if (error) {
      return json({ error: error.message }, 500);
    }

    const snapshots = (data ?? []) as SnapshotRow[];
    const interruptCount = snapshots.length;
    const focusTime = estimateFocusMinutes(snapshots);

    if (interruptCount === 0) {
      return json({ summary: '', focusTime: 0, interruptCount: 0 }, 200);
    }

    const apiKey = Deno.env.get('ANTHROPIC_API_KEY');
    if (!apiKey) {
      // Degrade gracefully: return the numbers without an AI narrative.
      return json({ summary: '', focusTime, interruptCount }, 200);
    }

    const summary = await summarise(apiKey, lang, snapshots);
    return json({ summary, focusTime, interruptCount }, 200);
  } catch (e) {
    return json({ error: String(e) }, 500);
  }
});

function estimateFocusMinutes(snapshots: SnapshotRow[]): number {
  if (snapshots.length === 0) return 0;
  const first = new Date(snapshots[0].created_at).getTime();
  const last = new Date(
    snapshots[snapshots.length - 1].created_at,
  ).getTime();
  return Math.max(0, Math.round((last - first) / 60000));
}

async function summarise(
  apiKey: string,
  locale: string,
  snapshots: SnapshotRow[],
): Promise<string> {
  const lines = snapshots
    .map((s, i) => {
      const time = new Date(s.created_at).toISOString().slice(11, 16);
      const tags = (s.tags ?? []).join(', ');
      const parts = [
        `${i + 1}. [${time}] ${s.task}`,
        s.progress ? `   progress: ${s.progress}` : '',
        s.next_step ? `   next: ${s.next_step}` : '',
        tags ? `   tags: ${tags}` : '',
      ];
      return parts.filter(Boolean).join('\n');
    })
    .join('\n');

  const system =
    `You are a calm, encouraging productivity companion. Summarise the user's ` +
    `deep-work day from their context snapshots in 2-3 short sentences. Be warm ` +
    `and specific about what they worked on, acknowledge interruptions without ` +
    `judgement, and end on an encouraging note. Write the summary in the language ` +
    `with locale code "${locale}". Do not list the snapshots back; synthesise.`;

  const res = await fetch(ANTHROPIC_API_URL, {
    method: 'POST',
    headers: {
      'content-type': 'application/json',
      'x-api-key': apiKey,
      'anthropic-version': '2023-06-01',
    },
    body: JSON.stringify({
      model: MODEL,
      max_tokens: 300,
      system,
      messages: [
        { role: 'user', content: `Today's snapshots:\n${lines}` },
      ],
    }),
  });

  if (!res.ok) {
    throw new Error(`anthropic ${res.status}: ${await res.text()}`);
  }
  const body = await res.json();
  const text = (body.content ?? [])
    .filter((b: { type: string }) => b.type === 'text')
    .map((b: { text: string }) => b.text)
    .join('')
    .trim();
  return text;
}

function json(payload: unknown, status: number): Response {
  return new Response(JSON.stringify(payload), {
    status,
    headers: { ...cors, 'content-type': 'application/json' },
  });
}
