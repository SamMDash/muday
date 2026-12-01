import type { Metadata } from 'next';
import Link from 'next/link';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { requestReset } from './actions';

export const metadata: Metadata = {
  title: 'Reset password',
  robots: { index: false, follow: false },
};

export default async function ForgotPasswordPage({
  searchParams,
}: {
  searchParams: Promise<{ error?: string; sent?: string }>;
}) {
  const { error, sent } = await searchParams;

  return (
    <>
      <SiteHeader userEmail={null} />
      <main id="main" className="container-page grid min-h-[60vh] place-items-center py-14">
        <div className="w-full max-w-sm">
          <h1 className="font-display text-[32px] leading-tight tracking-tight text-heading">
            Reset your password
          </h1>
          <p className="mt-2 text-sm text-muted">
            Enter your email and we&apos;ll send a secure link to choose a new password.
          </p>

          {sent ? (
            <p
              role="status"
              className="mt-6 rounded-[var(--radius-sm)] bg-success-soft px-4 py-3 text-sm text-success"
            >
              If that email has an account, a reset link is on its way. Check your spam
              folder if it doesn&apos;t arrive within a few minutes.
            </p>
          ) : (
            <>
              {error && (
                <p
                  role="alert"
                  className="mt-5 rounded-[var(--radius-sm)] bg-danger-soft px-4 py-3 text-sm text-danger"
                >
                  {error}
                </p>
              )}
              <form action={requestReset} className="mt-6 space-y-4">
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
                <button
                  type="submit"
                  className="h-12 w-full rounded-full bg-accent text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover active:bg-accent-pressed"
                >
                  Send reset link
                </button>
              </form>
            </>
          )}

          <p className="mt-6 text-sm text-muted">
            <Link href="/login" className="font-semibold text-accent hover:underline">
              Back to sign in
            </Link>
          </p>
        </div>
      </main>
      <SiteFooter />
    </>
  );
}
