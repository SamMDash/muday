export const dynamic = 'force-dynamic';

const SHA256_FINGERPRINT_PATTERN = /^([A-F0-9]{2}:){31}[A-F0-9]{2}$/;

export async function GET() {
  const fingerprints = (process.env.ANDROID_SHA256_CERT_FINGERPRINTS ?? '')
    .split(/[\s,]+/)
    .map((value) => value.trim().replaceAll('-', ':').toUpperCase())
    .filter(Boolean);

  if (
    fingerprints.length === 0 ||
    fingerprints.some((fingerprint) => !SHA256_FINGERPRINT_PATTERN.test(fingerprint))
  ) {
    return Response.json(
      { error: 'Android App Links are not configured.' },
      {
        status: 503,
        headers: { 'Cache-Control': 'no-store' },
      },
    );
  }

  const body = [
    {
      relation: ['delegate_permission/common.handle_all_urls'],
      target: {
        namespace: 'android_app',
        package_name: 'com.mudayshop.app',
        sha256_cert_fingerprints: [...new Set(fingerprints)],
      },
    },
  ];

  return Response.json(body, {
    headers: {
      'Cache-Control': 'public, max-age=3600, stale-while-revalidate=86400',
    },
  });
}
