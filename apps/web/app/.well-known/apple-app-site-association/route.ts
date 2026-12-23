export const dynamic = 'force-dynamic';

const TEAM_ID_PATTERN = /^[A-Z0-9]{10}$/;

export async function GET() {
  const teamId = process.env.APPLE_DEVELOPER_TEAM_ID?.trim().toUpperCase();

  if (!teamId || !TEAM_ID_PATTERN.test(teamId)) {
    return Response.json(
      { error: 'Apple Universal Links are not configured.' },
      {
        status: 503,
        headers: { 'Cache-Control': 'no-store' },
      },
    );
  }

  const body = {
    applinks: {
      apps: [],
      details: [
        {
          appIDs: [`${teamId}.com.mudayshop.app`],
          // Only paths handled by native GoRouter are associated with the app.
          // /auth/callback remains a browser/Supabase web callback.
          components: [
            { '/': '/product/*' },
            { '/': '/p/*' },
            { '/': '/reset-password' },
            { '/': '/reset-password/*' },
          ],
        },
      ],
    },
  };

  return Response.json(body, {
    headers: {
      'Cache-Control': 'public, max-age=3600, stale-while-revalidate=86400',
    },
  });
}
