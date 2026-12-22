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
      <main id="main" className="container-page grid min-h-[65vh] place-items-center py-16">
        <section className="w-full max-w-md rounded-[var(--radius)] border border-line bg-surface p-6 shadow-[0_12px_36px_rgba(48,35,24,0.06)] sm:p-9">
          <p className="text-[10px] font-semibold uppercase tracking-[0.2em] text-accent">MUDAY · Account access</p>\n          <h1 className="mt-3 font-display text-[32px] leading-tight tracking-tight text-heading">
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
                    className="h-12 w-full rounded-[var(--radius-sm)] border border-line bg-surface-variant px-4 text-sm text-ink transition-[border-color,box-shadow] placeholder:text-muted focus:border-accent focus:outline-none focus-visible:ring-2 focus-visible:ring-accent/25"
                  />
                </div>
                <button
                  type="submit"
                  className="h-12 w-full rounded-full bg-accent text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover active:bg-accent-pressed focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent focus-visible:ring-offset-2"
                >
                  Send reset link
                </button>
              </form>
            </>
          )}

          <div className="mt-6 flex flex-wrap items-center justify-between gap-3 text-sm">
            <Link href="/login" className="font-semibold text-accent hover:underline">
              Back to sign in
            </Link>
            <Link href="/register" className="text-muted hover:text-accent">
              Create an account
            </Link>
          </div>
        </section>
      </main>
      <SiteFooter />
    </>
  );
}
