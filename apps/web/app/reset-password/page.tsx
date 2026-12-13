import type { Metadata } from 'next';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { updatePassword } from './actions';

export const metadata: Metadata = {
  title: 'Choose a new password',
  robots: { index: false, follow: false },
};

export default async function ResetPasswordPage({
  searchParams,
}: {
  searchParams: Promise<{ error?: string }>;
}) {
  const { error } = await searchParams;
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();

  if (!user) redirect('/forgot-password');

  return (
    <>
      <SiteHeader userEmail={user.email ?? null} />
      <main id="main" className="container-page grid min-h-[65vh] place-items-center py-16">
        <section className="w-full max-w-md rounded-[var(--radius)] border border-line bg-surface p-6 shadow-[0_12px_36px_rgba(48,35,24,0.06)] sm:p-9">
          <p className="text-[10px] font-semibold uppercase tracking-[0.2em] text-accent">MUDAY · Account access</p>\n          <h1 className="mt-3 font-display text-[32px] leading-tight tracking-tight text-heading">
            Choose a new password
          </h1>
          <p className="mt-2 text-sm text-muted">Signed in as {user.email}.</p>

          {error && (
            <p
              role="alert"
              className="mt-5 rounded-[var(--radius-sm)] bg-danger-soft px-4 py-3 text-sm text-danger"
            >
              {error}
            </p>
          )}

          <form action={updatePassword} className="mt-6 space-y-4">
            <div>
              <label htmlFor="password" className="mb-1.5 block text-[13px] font-medium text-ink">
                New password
              </label>
              <input
                id="password"
                name="password"
                type="password"
                autoComplete="new-password"
                minLength={8}
                required
                className="h-12 w-full rounded-[var(--radius-sm)] border border-line bg-surface-variant px-4 text-sm text-ink transition-[border-color,box-shadow] focus:border-accent focus:outline-none focus-visible:ring-2 focus-visible:ring-accent/25"
              />
            </div>
            <div>
              <label htmlFor="confirm" className="mb-1.5 block text-[13px] font-medium text-ink">
                Confirm new password
              </label>
              <input
                id="confirm"
                name="confirm"
                type="password"
                autoComplete="new-password"
                minLength={8}
                required
                className="h-12 w-full rounded-[var(--radius-sm)] border border-line bg-surface px-4 text-sm text-ink focus:border-accent focus:outline-none"
              />
            </div>
            <button
              type="submit"
              className="h-12 w-full rounded-full bg-accent text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover active:bg-accent-pressed focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent focus-visible:ring-offset-2"
            >
              Save new password
            </button>
          </form>

          <p className="mt-6 text-sm text-muted">
            <Link href="/account" className="font-semibold text-accent hover:underline">
              Back to your account
            </Link>
          </p>
        </section>
      </main>
      <SiteFooter />
    </>
  );
}
