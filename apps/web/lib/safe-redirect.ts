/**
 * Restricts post-authentication redirects to paths on the current site.
 * Rejects protocol-relative URLs, backslashes and control characters.
 */
export function safeInternalPath(
  value: string | null | undefined,
  fallback = '/account',
): string {
  if (
    !value ||
    !value.startsWith('/') ||
    value.startsWith('//') ||
    value.includes('\\') ||
    /[\u0000-\u001f\u007f]/.test(value)
  ) {
    return fallback;
  }

  try {
    const parsed = new URL(value, 'https://muday.invalid');
    if (parsed.origin !== 'https://muday.invalid') return fallback;
    return `${parsed.pathname}${parsed.search}${parsed.hash}`;
  } catch {
    return fallback;
  }
}
