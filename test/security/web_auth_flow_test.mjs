import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import test from 'node:test';

const root = join(dirname(fileURLToPath(import.meta.url)), '../..');
const read = (path) => readFileSync(join(root, path), 'utf8');

const login = read('apps/web/app/login/actions.ts');
const signup = read('apps/web/app/register/actions.ts');
const reset = read('apps/web/app/forgot-password/actions.ts');
const callback = read('apps/web/app/auth/callback/route.ts');
const siteOrigin = read('apps/web/lib/site-origin.ts');
const supabaseConfig = read('supabase/config.toml');
const safeRedirect = read('apps/web/lib/safe-redirect.ts');
const settingsActions = read('apps/web/app/account/settings/actions.ts');
const settingsPage = read('apps/web/app/account/settings/page.tsx');
const resetPage = read('apps/web/app/reset-password/actions.ts');

test('OAuth and signup callbacks use an explicitly configured site origin', () => {
  assert.match(login, /getSiteOrigin\(\)/);
  assert.match(signup, /getSiteOrigin\(\)/);
  assert.doesNotMatch(login, /headers\(\).*get\(['"]origin['"]\)/s);
  assert.doesNotMatch(signup, /headers\(\).*get\(['"]origin['"]\)/s);
  assert.match(login, /\/auth\/callback/);
  assert.match(signup, /\/auth\/callback/);
});

test('signup confirmation can be resent without exposing email addresses in URLs', () => {
  assert.match(signup, /export async function resendConfirmation/);
  assert.match(signup, /supabase\.auth\.resend/);
  assert.match(signup, /redirect\('\/register\?sent=1'\)/);
  assert.doesNotMatch(signup, /encodeURIComponent\(email\)/);
  assert.match(read('apps/web/app/register/page.tsx'), /Resend confirmation email/);
});

test('password recovery does not disclose whether an email is registered', () => {
  assert.match(reset, /resetPasswordForEmail/);
  assert.match(reset, /password reset request failed/);
  assert.match(reset, /redirect\('\/forgot-password\?sent=1'\)/);
  assert.doesNotMatch(reset, /error\.message/);
  assert.match(reset, /getSiteOrigin\(\)/);
});

test('auth callback redirects only to the configured site origin', () => {
  assert.match(callback, /getSiteOrigin\(\)/);
  assert.match(siteOrigin, /process\.env\.NEXT_PUBLIC_SITE_URL/);
  assert.match(siteOrigin, /process\.env\.VERCEL_URL/);
  assert.match(siteOrigin, /process\.env\.VERCEL_ENV === 'production'/);
  assert.match(siteOrigin, /https:\/\/app\.mudayshop\.com/);
  assert.doesNotMatch(callback, /new URL\(next, origin\).*request\.url/s);
  assert.doesNotMatch(callback, /const \{ searchParams, origin \}/);
  assert.match(callback, /status: 503/);
});

test('Supabase redirect allowlist covers only this Vercel project preview host pattern', () => {
  assert.match(supabaseConfig, /https:\/\/muday-\*-muday\.vercel\.app\/\*\*/);
  assert.match(supabaseConfig, /https:\/\/app\.mudayshop\.com\/auth\/callback/);
  assert.match(supabaseConfig, /muday:\/\/auth/);
});

test('OAuth callback exchanges PKCE code and restricts the return path', () => {
  assert.match(callback, /exchangeCodeForSession\(code\)/);
  assert.match(callback, /safeInternalPath\(requestUrl\.searchParams\.get\('next'\)\)/);
  assert.match(safeRedirect, /value\.startsWith\('\/\/'\)/);
  assert.match(safeRedirect, /value\.includes\('\\\\'\)/);
});

test('email change requires an authenticated session and a reauthentication nonce', () => {
  assert.match(settingsActions, /supabase\.auth\.reauthenticate\(\)/);
  assert.match(settingsActions, /if \(!user\?\.email\)/);
  assert.ok(settingsActions.includes(String.raw`if (!/^\d{6}$/.test(nonce))`));
  assert.match(settingsActions, /supabase\.auth\.updateUser\([\s\S]*\{ email, nonce \}/);
  assert.match(settingsActions, /emailRedirectTo/);
  assert.match(settingsActions, /getSiteOrigin\(\)/);
  assert.match(settingsPage, /Send email-change verification code/);
  assert.match(settingsPage, /name="nonce"/);
});

test('account settings does not nest server-action forms', () => {
  let depth = 0;
  for (const match of settingsPage.matchAll(/<\/?form\b/g)) {
    if (match[0].startsWith('</')) depth -= 1;
    else depth += 1;
    assert.ok(depth >= 0 && depth <= 1, 'HTML forms must not be nested');
  }
  assert.equal(depth, 0);
});

test('password reset action only updates a signed-in recovery session', () => {
  assert.match(resetPage, /supabase\.auth\.updateUser\(\{ password \}\)/);
  assert.match(read('apps/web/app/reset-password/page.tsx'), /if \(!user\) redirect\('\/forgot-password'\)/);
});

test('OAuth initiation failures expose only a generic message', () => {
  assert.match(login, /social sign-in initiation failed/);
  assert.match(login, /error\?\.code/);
  assert.match(login, /Unable to start social sign-in/);
  assert.doesNotMatch(login, /error\?\.message/);
});

test('editing an approved or rejected seller listing resubmits it for moderation', () => {
  const productActions = read('apps/web/app/seller/dashboard/products/actions.ts');
  assert.match(productActions, /select\('id, images, status'\)/);
  assert.match(productActions, /ownedProduct\.status === 'approved' \|\| ownedProduct\.status === 'rejected'/);
  assert.match(productActions, /status: 'pending'/);
});

test('seller application uses the canonical callback and does not expose email or auth errors', () => {
  const sellerApply = read('apps/web/app/seller/apply/actions.ts');
  assert.match(sellerApply, /getSiteOrigin\(\)/);
  assert.doesNotMatch(sellerApply, /headers\(\)/);
  assert.match(sellerApply, /seller application signup failed/);
  assert.doesNotMatch(sellerApply, /fail\(error\.message\)/);
  assert.match(sellerApply, /redirect\('\/seller\/application-submitted'\)/);
  assert.doesNotMatch(sellerApply, /application-submitted\?email=/);
});

test('review submission validates product UUID and returns generic database errors', () => {
  const reviewAction = read('apps/web/app/product/[id]/review-actions.ts');
  assert.match(reviewAction, /uuid\.test\(productId\)/);
  assert.match(reviewAction, /requestedSlug/);
  assert.match(reviewAction, /product review submission failed/);
  assert.doesNotMatch(reviewAction, /back\(error\.message\)/);
});
