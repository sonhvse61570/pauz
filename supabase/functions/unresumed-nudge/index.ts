// supabase/functions/unresumed-nudge/index.ts
//
// Pauz — unresumed-snapshot nudge
//
// Finds snapshots that are still `active`, were captured a while ago, and were
// never resumed nor nudged, then sends each owner's devices an FCM push with a
// "Resume" deep link (data.route = /snapshot/<id>). Marks `nudged_at` so each
// snapshot is nudged at most once.
//
// Auth: invoked server-side (cron via pg_net, or `workflow_dispatch`) — uses the
// SERVICE_ROLE key to bypass RLS. FCM uses a Firebase service-account JSON in the
// `FCM_SERVICE_ACCOUNT` secret to mint a short-lived OAuth token (HTTP v1 API).
//
// Required secrets: SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, FCM_SERVICE_ACCOUNT,
// and optionally FCM_PROJECT_ID (defaults to the service account's project_id).
//
// Env knobs: NUDGE_AGE_HOURS (default 18).

import { createClient } from 'jsr:@supabase/supabase-js@2';

const AGE_HOURS = Number(Deno.env.get('NUDGE_AGE_HOURS') ?? '18');

Deno.serve(async (req) => {
  if (req.method !== 'POST' && req.method !== 'GET') {
    return json({ error: 'method not allowed' }, 405);
  }
  try {
    const supabase = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    );

    const cutoff = new Date(Date.now() - AGE_HOURS * 3600_000).toISOString();

    // Stale, unresumed, not-yet-nudged active snapshots.
    const { data: snaps, error: snapErr } = await supabase
      .from('snapshots')
      .select('id, user_id, task, next_step')
      .eq('status', 'active')
      .is('resumed_at', null)
      .is('nudged_at', null)
      .lt('created_at', cutoff)
      .limit(500);
    if (snapErr) throw snapErr;
    if (!snaps || snaps.length === 0) return json({ sent: 0, snapshots: 0 });

    const { accessToken, projectId } = await fcmAuth();

    let sent = 0;
    const nudgedIds: string[] = [];
    for (const s of snaps) {
      const { data: tokens } = await supabase
        .from('device_tokens')
        .select('token')
        .eq('user_id', s.user_id);
      if (!tokens || tokens.length === 0) continue;

      for (const t of tokens) {
        const ok = await sendFcm(accessToken, projectId, t.token, {
          title: 'Resume your work?',
          body: s.task,
          route: `/snapshot/${s.id}`,
        });
        if (ok) sent++;
      }
      nudgedIds.push(s.id);
    }

    if (nudgedIds.length > 0) {
      await supabase
        .from('snapshots')
        .update({ nudged_at: new Date().toISOString() })
        .in('id', nudgedIds);
    }

    return json({ sent, snapshots: nudgedIds.length });
  } catch (e) {
    return json({ error: String(e?.message ?? e) }, 500);
  }
});

// --- FCM HTTP v1 ---------------------------------------------------------------

async function fcmAuth(): Promise<{ accessToken: string; projectId: string }> {
  const sa = JSON.parse(Deno.env.get('FCM_SERVICE_ACCOUNT')!);
  const projectId = Deno.env.get('FCM_PROJECT_ID') ?? sa.project_id;
  const now = Math.floor(Date.now() / 1000);
  const claim = {
    iss: sa.client_email,
    scope: 'https://www.googleapis.com/auth/firebase.messaging',
    aud: sa.token_uri,
    iat: now,
    exp: now + 3600,
  };
  const jwt = await signJwt(claim, sa.private_key);
  const res = await fetch(sa.token_uri, {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: jwt,
    }),
  });
  const body = await res.json();
  if (!res.ok) throw new Error(`fcm auth failed: ${JSON.stringify(body)}`);
  return { accessToken: body.access_token, projectId };
}

async function sendFcm(
  accessToken: string,
  projectId: string,
  token: string,
  msg: { title: string; body: string; route: string },
): Promise<boolean> {
  const res = await fetch(
    `https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`,
    {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${accessToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        message: {
          token,
          notification: { title: msg.title, body: msg.body },
          data: { route: msg.route },
          android: { priority: 'high' },
        },
      }),
    },
  );
  return res.ok;
}

async function signJwt(
  claim: Record<string, unknown>,
  privateKeyPem: string,
): Promise<string> {
  const header = { alg: 'RS256', typ: 'JWT' };
  const enc = (o: unknown) => b64url(new TextEncoder().encode(JSON.stringify(o)));
  const unsigned = `${enc(header)}.${enc(claim)}`;
  const key = await crypto.subtle.importKey(
    'pkcs8',
    pemToDer(privateKeyPem),
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const sig = await crypto.subtle.sign(
    'RSASSA-PKCS1-v1_5',
    key,
    new TextEncoder().encode(unsigned),
  );
  return `${unsigned}.${b64url(new Uint8Array(sig))}`;
}

function pemToDer(pem: string): ArrayBuffer {
  const b64 = pem
    .replace(/-----BEGIN PRIVATE KEY-----/, '')
    .replace(/-----END PRIVATE KEY-----/, '')
    .replace(/\s+/g, '');
  const bin = atob(b64);
  const bytes = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
  return bytes.buffer;
}

function b64url(bytes: Uint8Array): string {
  let bin = '';
  for (const b of bytes) bin += String.fromCharCode(b);
  return btoa(bin).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
}
