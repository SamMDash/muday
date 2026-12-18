import type { Metadata } from 'next';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { signIn, signInWithProvider } from './actions';
import { safeInternalPath } from '@/lib/safe-redirect';

export const metadata: Metadata = {
  title: 'Sign in',
  robots: { index: false, follow: false },
};

export default async function LoginPage({
  searchParams,
}: {
  searchParams: Promise<{ error?: string; next?: string }>;
}) {
  const { error, next } = await searchParams;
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
        <section className="w-full max-w-md rounded-[var(--radius)] border border-line bg-surface p-6 shadow-[0_12px_36px_rgba(48,35,24,0.06)] sm:p-9">
          <p className="text-[10px] font-semibold uppercase tracking-[0.2em] text-accent">MUDAY · Welcome back</p>
          <h1 className="mt-3 font-display text-[32px] leading-tight tracking-tight text-heading">
            Welcome back
          </h1>
          <p className="mt-2 text-sm text-muted">
            Sign in to track orders, save pieces and check out faster.
          </p>

          {error && (
            <p
              role="alert"
              className="mt-5 rounded-[var(--radius-sm)] bg-danger-soft px-4 py-3 text-sm text-danger"
            >
              {error}
            </p>
          )}

          <div className="mt-5 grid grid-cols-2 gap-3">
            <form action={signInWithProvider}>
              <input type="hidden" name="provider" value="google" />
              <input type="hidden" name="next" value={safeNext} />
              <button
                type="submit"
                className="flex h-11 w-full items-center justify-center rounded-full border border-line bg-surface text-sm font-semibold text-ink transition-colors hover:bg-surface-variant focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent"
              >
                Continue with Google
              </button>
            </form>
            <form action={signInWithProvider}>
              <input type="hidden" name="provider" value="apple" />
              <input type="hidden" name="next" value={safeNext} />
              <button
                type="submit"
                className="flex h-11 w-full items-center justify-center rounded-full border border-line bg-surface text-sm font-semibold text-ink transition-colors hover:bg-surface-variant focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent"
              >
                Continue with Apple
              </button>
            </form>
          </div>
          <div className="my-5 flex items-center gap-3 text-[11px] uppercase tracking-[0.16em] text-muted-2">
            <span className="h-px flex-1 bg-line" />
            or sign in with email
            <span className="h-px flex-1 bg-line" />
          </div>

          <form action={signIn} className="mt-6 space-y-4">
            <input type="hidden" name="next" value={safeNext} />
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
                className="h-12 w-full rounded-[var(--radius-sm)] border border-line bg-surface-variant px-4 text-sm text-ink transition-[border-color,box-shadow] focus:border-accent focus:outline-none focus-visible:ring-2 focus-visible:ring-accent/25"
              />
            </div>
            <div>
              <label htmlFor="password" className="mb-1.5 block text-[13px] font-medium text-ink">
                Password
              </label>
              <input
                id="password"
                name="password"
                type="password"
                autoComplete="current-password"
                required
                className="h-12 w-full rounded-[var(--radius-sm)] border border-line bg-surface px-4 text-sm text-ink focus:border-accent focus:outline-none"
              />
            </div>
            <button
              type="submit"
              className="h-12 w-full rounded-full bg-accent text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover active:bg-accent-pressed focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent focus-visible:ring-offset-2"
            >
              Sign in
            </button>
            <div className="flex items-center justify-between text-[13px]">
              <Link href="/forgot-password" className="text-muted hover:text-accent">
                Forgot password?
              </Link>
              <Link href={`/register?next=${encodeURIComponent(safeNext)}`} className="font-semibold text-accent hover:underline">
                Create account
              </Link>
            </div>
          </form>

          <p className="mt-6 text-sm text-muted">
            New to MUDAY?{' '}
            <Link href={`/register?next=${encodeURIComponent(safeNext)}`} className="font-semibold text-accent hover:underline">
              Create your account
            </Link>{' '}
            Your account keeps your saved pieces and order information together.
          </p>
          <p className="mt-4 text-xs text-muted-2">
            <Link href="/" className="underline underline-offset-4 hover:text-accent">
              Back to the shop
            </Link>
          </p>
        </section>
      </main>
      <SiteFooter />
    </>
  );
}
