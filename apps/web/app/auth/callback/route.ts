import { NextResponse } from 'next/server';
import { createClient } from '@/lib/supabase/server';
import { safeInternalPath } from '@/lib/safe-redirect';

function configuredSiteOrigin(): string | null {
  const configuredOrigin = process.env.NEXT_PUBLIC_SITE_URL ?? '';
  try {
    const parsed = new URL(configuredOrigin);
    if (parsed.protocol !== 'https:' && parsed.hostname !== 'localhost') return null;
    return parsed.origin;
  } catch {
    return null;
  }
}

export async function GET(request: Request) {
  const requestUrl = new URL(request.url);
  const code = requestUrl.searchParams.get('code');
  const next = safeInternalPath(requestUrl.searchParams.get('next'));
  const origin = configuredSiteOrigin();

  if (!origin) {
    return NextResponse.json(
      { error: 'Authentication callback is not configured.' },
      { status: 503 },
    );
  }

  if (code) {
    const supabase = await createClient();
    const { error } = await supabase.auth.exchangeCodeForSession(code);
    if (!error) {
      return NextResponse.redirect(new URL(next, origin));
    }
  }

  return NextResponse.redirect(
    new URL(
      `/login?error=${encodeURIComponent('That link is invalid or has expired. Try again.')}`,
      origin,
    ),
  );
}
