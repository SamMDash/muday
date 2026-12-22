import type { Metadata } from 'next';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { resendConfirmation, signUp } from './actions';
import { safeInternalPath } from '@/lib/safe-redirect';
import { AuthPasswordField } from '@/components/auth-password-field';

export const metadata: Metadata = {
  title: 'Create account',
  robots: { index: false, follow: false },
};

export default async function RegisterPage({
  searchParams,
}: {
  searchParams: Promise<{ error?: string; sent?: string; resent?: string; next?: string }>;
}) {
  const { error, sent, resent, next } = await searchParams;
  const safeNext = safeInternalPath(next);
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (user) redirect(safeNext);

  return (
    <>
      <SiteHeader userEmail={null} />
      <main id="main" className="container-page grid min-h-[65vh] place-items-center py-16">
        <div className="w-full max-w-md">
          {sent ? (
            <div className="rounded-[var(--radius-md)] border border-line bg-surface p-7 text-center shadow-[0_12px_36px_rgba(48,35,24,0.06)] sm:p-9">
              <h1 className="font-display text-[28px] leading-tight text-heading">
                Check your inbox
              </h1>
              <p className="mt-3 text-sm leading-relaxed text-muted">
                If the address can be registered, a confirmation link has been sent. Check your inbox and spam folder.
              </p>
              {resent && (
                <p role="status" className="mt-4 rounded-[var(--radius-sm)] bg-success-soft px-4 py-3 text-sm text-success">
                  If the address is eligible, a new confirmation link has been sent.
                </p>
              )}
              {error && (
                <p role="alert" className="mt-4 rounded-[var(--radius-sm)] bg-danger-soft px-4 py-3 text-sm text-danger">
                  {error}
                </p>
              )}
              <form action={resendConfirmation} className="mt-6 space-y-3 text-left">
                <input type="hidden" name="next" value={safeNext} />
                <label className="block">
                  <span className="mb-1.5 block text-sm font-medium text-ink">Email address</span>
                  <input name="email" type="email" autoComplete="email" required className="h-12 w-full rounded-[var(--radius-sm)] border border-line bg-surface px-4 text-sm text-ink" />
                </label>
                <button type="submit" className="h-11 w-full rounded-full border border-line px-5 text-sm font-semibold text-ink hover:border-ink">
                  Resend confirmation email
                </button>
              </form>
              <Link
                href={`/login?next=${encodeURIComponent(safeNext)}`}
                className="mt-6 inline-flex h-11 items-center rounded-full bg-accent px-6 text-sm font-semibold text-on-accent hover:bg-accent-hover"
              >
                Back to sign in
              </Link>
            </div>
          ) : (
            <>
              <section className="rounded-[var(--radius)] border border-line bg-surface p-6 shadow-[0_12px_36px_rgba(48,35,24,0.06)] sm:p-9">
              <p className="text-[10px] font-semibold uppercase tracking-[0.2em] text-accent">MUDAY · Join the marketplace</p>
              <h1 className="mt-3 font-display text-[32px] leading-tight tracking-tight text-heading">
                Create your account
              </h1>
              <p className="mt-2 text-sm text-muted">
                One account for the website and the MUDAY app. Track orders, save
                pieces and check out faster.
              </p>

              {error && (
                <p
                  role="alert"
                  className="mt-5 rounded-[var(--radius-sm)] bg-danger-soft px-4 py-3 text-sm text-danger"
                >
                  {error}
                </p>
              )}

              <form action={signUp} className="mt-6 space-y-4">
                <input type="hidden" name="next" value={safeNext} />
                <div>
                  <label htmlFor="name" className="mb-1.5 block text-[13px] font-medium text-ink">
                    Full name
                  </label>
                  <input
                    id="name"
                    name="name"
                    type="text"
                    autoComplete="name"
                    required
                    className="h-12 w-full rounded-[var(--radius-sm)] border border-line bg-surface-variant px-4 text-sm text-ink transition-[border-color,box-shadow] focus:border-accent focus:outline-none focus-visible:ring-2 focus-visible:ring-accent/25"
                  />
                </div>
                <div>
                  <label htmlFor="email" className="mb-1.5 block text-[13px] font-medium text-ink">
                    Email
                  </label>
                  <input
                    id="email"
                    name="email"
                    type="email"
                    autoComplete="email"
                    required
                    className="h-12 w-full rounded-[var(--radius-sm)] border border-line bg-surface px-4 text-sm text-ink focus:border-accent focus:outline-none"
                  />
                </div>
                <AuthPasswordField
                  id="password"
                  name="password"
                  label="Password"
                  autoComplete="new-password"
                  minLength={8}
                  showStrength
                />
                <AuthPasswordField
                  id="confirm"
                  name="confirm"
                  label="Confirm password"
                  autoComplete="new-password"
                  minLength={8}
                />
                <button
                  type="submit"
                  className="h-12 w-full rounded-full bg-accent text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover active:bg-accent-pressed focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent focus-visible:ring-offset-2"
                >
                  Create account
                </button>
              </form>
              <p className="mt-4 text-center text-xs leading-relaxed text-muted-2">
                By creating an account, you agree to our{' '}
                <Link href="/terms" className="font-semibold text-accent underline-offset-4 hover:underline">
                  Terms of Service
                </Link>{' '}
                and{' '}
                <Link href="/privacy" className="font-semibold text-accent underline-offset-4 hover:underline">
                  Privacy Policy
                </Link>.
              </p>
              </section>

              <p className="mt-6 text-sm text-muted">
                Already have an account?{' '}
                <Link href="/login" className="font-semibold text-accent hover:underline">
                  Sign in
                </Link>
              </p>
            </>
          )}
        </div>
      </main>
      <SiteFooter />
    </>
  );
}
