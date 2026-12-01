import type { Metadata } from 'next';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { signIn } from './actions';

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
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (user) redirect(next?.startsWith('/') ? next : '/account');

  return (
    <>
      <SiteHeader userEmail={null} />
      <main id="main" className="container-page grid min-h-[60vh] place-items-center py-14">
        <div className="w-full max-w-sm">
          <h1 className="font-display text-[32px] leading-tight tracking-tight text-heading">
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

          <form action={signIn} className="mt-6 space-y-4">
            <input type="hidden" name="next" value={next ?? '/account'} />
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
              className="h-12 w-full rounded-full bg-accent text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover active:bg-accent-pressed"
            >
              Sign in
            </button>
            <div className="flex items-center justify-between text-[13px]">
              <Link href="/forgot-password" className="text-muted hover:text-accent">
                Forgot password?
              </Link>
              <Link href="/register" className="font-semibold text-accent hover:underline">
                Create account
              </Link>
            </div>
          </form>

          <p className="mt-6 text-sm text-muted">
            New to MUDAY?{' '}
            <Link href="/register" className="font-semibold text-accent hover:underline">
              Create your account
            </Link>{' '}
            — it takes a minute and your bag carries over.
          </p>
          <p className="mt-4 text-xs text-muted-2">
            <Link href="/" className="underline underline-offset-4 hover:text-accent">
              Back to the shop
            </Link>
          </p>
        </div>
      </main>
      <SiteFooter />
    </>
  );
}
