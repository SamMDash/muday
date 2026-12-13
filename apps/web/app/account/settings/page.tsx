import type { Metadata } from 'next';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { changePassword, updateProfile } from './actions';

export const metadata: Metadata = {
  title: 'Account settings',
  robots: { index: false, follow: false },
};

const fieldClass =
  'h-12 w-full rounded-[var(--radius-sm)] border border-line bg-surface px-4 text-sm text-ink placeholder:text-muted-2 focus:border-accent focus:outline-none';

export default async function SettingsPage({
  searchParams,
}: {
  searchParams: Promise<{ saved?: string; passwordChanged?: string; error?: string }>;
}) {
  const { saved, passwordChanged, error } = await searchParams;
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=/account/settings');

  const { data: profile } = await supabase
    .from('profiles')
    .select('name, phone')
    .eq('id', user.id)
    .maybeSingle();

  return (
    <>
      <SiteHeader userEmail={user.email ?? null} />
      <main id="main" className="account-page container-page py-10 lg:py-14">
        <nav aria-label="Breadcrumb" className="text-sm text-muted">
          <Link href="/account" className="hover:text-accent">Account</Link>
          <span aria-hidden="true"> / </span>
          <span className="text-ink">Settings</span>
        </nav>
        <h1 className="mt-3 font-display text-[32px] tracking-tight text-heading sm:text-[38px]">
          Account settings
        </h1>
        <p className="mt-2 max-w-xl text-sm text-muted">
          Keep your name and phone number current so deliveries and order updates reach you.
        </p>

        {saved && (
          <p role="status" className="mt-6 rounded-[var(--radius-sm)] bg-success-soft px-4 py-3 text-sm text-success">
            Profile updated.
          </p>
        )}
        {passwordChanged && (
          <p role="status" className="mt-6 rounded-[var(--radius-sm)] bg-success-soft px-4 py-3 text-sm text-success">
            Password changed.
          </p>
        )}
        {error && (
          <p role="alert" className="mt-6 rounded-[var(--radius-sm)] bg-danger-soft px-4 py-3 text-sm text-danger">
            {error}
          </p>
        )}

        <div className="mt-8 grid gap-6 lg:grid-cols-2">
          <section className="account-panel rounded-[var(--radius)] border border-line bg-surface p-6">
            <h2 className="font-display text-xl text-heading">Your details</h2>
            <form action={updateProfile} className="mt-5 space-y-4">
              <label className="block">
                <span className="mb-1.5 block text-sm font-medium text-ink">Full name</span>
                <input
                  name="fullName"
                  required
                  defaultValue={profile?.name ?? ''}
                  autoComplete="name"
                  className={fieldClass}
                />
              </label>
              <label className="block">
                <span className="mb-1.5 block text-sm font-medium text-ink">Phone</span>
                <input
                  name="phone"
                  type="tel"
                  defaultValue={profile?.phone ?? ''}
                  placeholder="+251 9•• ••• •••"
                  autoComplete="tel"
                  className={fieldClass}
                />
              </label>
              <label className="block">
                <span className="mb-1.5 block text-sm font-medium text-ink">Email</span>
                <input
                  value={user.email ?? ''}
                  readOnly
                  disabled
                  className={`${fieldClass} cursor-not-allowed bg-surface-variant text-muted`}
                />
                <span className="mt-1.5 block text-xs text-muted-2">
                  Email is tied to your sign-in and cannot be changed here.
                </span>
              </label>
              <button
                type="submit"
                className="inline-flex h-11 items-center rounded-full bg-accent px-5 text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover"
              >
                Save details
              </button>
            </form>
          </section>

          <section className="rounded-[var(--radius)] border border-line bg-surface p-6">
            <h2 className="font-display text-xl text-heading">Password</h2>
            <p className="mt-1 text-sm text-muted">
              Use at least 8 characters. You stay signed in on this device.
            </p>
            <form action={changePassword} className="mt-5 space-y-4">
              <label className="block">
                <span className="mb-1.5 block text-sm font-medium text-ink">Current password</span>
                <input
                  name="currentPassword"
                  type="password"
                  autoComplete="current-password"
                  className={fieldClass}
                />
              </label>
              <label className="block">
                <span className="mb-1.5 block text-sm font-medium text-ink">New password</span>
                <input
                  name="newPassword"
                  type="password"
                  required
                  minLength={8}
                  autoComplete="new-password"
                  className={fieldClass}
                />
              </label>
              <label className="block">
                <span className="mb-1.5 block text-sm font-medium text-ink">Confirm new password</span>
                <input
                  name="confirmPassword"
                  type="password"
                  required
                  minLength={8}
                  autoComplete="new-password"
                  className={fieldClass}
                />
              </label>
              <button
                type="submit"
                className="inline-flex h-11 items-center rounded-full border border-ink px-5 text-sm font-semibold text-ink transition-colors hover:bg-ink hover:text-bg"
              >
                Update password
              </button>
            </form>
          </section>
        </div>

        <p className="mt-8 text-sm text-muted">
          Looking for addresses?{' '}
          <Link href="/account/addresses" className="font-medium text-accent underline-offset-4 hover:underline">
            Manage delivery addresses
          </Link>
        </p>
      </main>
      <SiteFooter />
    </>
  );
}
