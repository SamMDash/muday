/**
 * Returns the canonical origin for auth links. Production always uses the
 * custom app domain; preview deployments use Vercel's deployment URL so an
 * OAuth/recovery link returns to the preview that initiated it.
 */
export function getSiteOrigin(): string | null {
  const configuredOrigin = process.env.NEXT_PUBLIC_SITE_URL?.trim();
  const deploymentUrl = process.env.VERCEL_URL?.trim();
  const fallbackOrigin = process.env.VERCEL_ENV === 'production'
    ? 'https://app.mudayshop.com'
    : deploymentUrl
      ? `https://${deploymentUrl}`
      : 'http://localhost:3000';
  const candidate = configuredOrigin || fallbackOrigin;

  try {
    const parsed = new URL(candidate);
    if (parsed.protocol !== 'https:' && parsed.hostname !== 'localhost') return null;
    if (parsed.username || parsed.password) return null;
    return parsed.origin;
  } catch {
    return null;
  }
}
