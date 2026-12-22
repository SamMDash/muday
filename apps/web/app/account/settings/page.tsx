import type { Metadata } from 'next';
import Link from 'next/link';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { changeEmail, changePassword, requestEmailChangeCode, updateProfile } from './actions';

export const metadata: Metadata = {
  title: 'Account settings',
  robots: { index: false, follow: false },
};

const fieldClass =
  'h-12 w-full rounded-[var(--radius-sm)] border border-line bg-surface px-4 text-sm text-ink placeholder:text-muted-2 transition-[border-color,box-shadow] focus:border-accent focus:outline-none focus-visible:ring-2 focus-visible:ring-accent/25';

export default async function SettingsPage({
  searchParams,
}: {
  searchParams: Promise<{ saved?: string; passwordChanged?: string; error?: string; reauthSent?: string; emailChangeSent?: string }>;
}) {
  const { saved, passwordChanged, error, reauthSent, emailChangeSent } = await searchParams;
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=/account/settings');

  const { data: profile } = await supabase
    .from('profiles')
    .select('name, phone_number')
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
        <p className="mt-8 text-[10px] font-semibold uppercase tracking-[0.18em] text-accent">Personal details</p>
        <h1 className="mt-2 font-display text-[34px] tracking-tight text-heading sm:text-[40px]">
          Account settings
        </h1>
        <p className="mt-2 max-w-xl text-sm text-muted">
          Manage the contact details associated with your MUDAY account and update your sign-in password.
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
        {reauthSent && !emailChangeSent && (
          <p role="status" className="mt-6 rounded-[var(--radius-sm)] bg-success-soft px-4 py-3 text-sm text-success">
            A verification code was sent to your current email. Enter it in the email-change form below.
          </p>
        )}
        {emailChangeSent && (
          <p role="status" className="mt-6 rounded-[var(--radius-sm)] bg-success-soft px-4 py-3 text-sm text-success">
            Confirmation links have been sent. Follow the instructions in your current and new email inboxes. Your sign-in address changes only after confirmation.
          </p>
        )}
        {error && (
          <p role="alert" className="mt-6 rounded-[var(--radius-sm)] bg-danger-soft px-4 py-3 text-sm text-danger">
            {error}
          </p>
        )}

        <div className="mt-8 grid gap-6 lg:grid-cols-2">
          <section className="account-panel rounded-[var(--radius)] border border-line bg-surface p-6 shadow-[0_8px_28px_rgba(48,35,24,0.035)]">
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
                  defaultValue={profile?.phone_number ?? ''}
                  placeholder="+251 9•• ••• •••"
                  autoComplete="tel"
                  className={fieldClass}
                />
              </label>
              <div className="block">
                <span className="mb-1.5 block text-sm font-medium text-ink">Current email</span>
                <input
                  value={user.email ?? ''}
                  readOnly
                  disabled
                  className={`${fieldClass} cursor-not-allowed bg-surface-variant text-muted`}
                />
                <p className="mt-1.5 text-xs text-muted-2">
                  Changing your sign-in email requires a verification code sent to this address and confirmation of the new address.
                </p>
                <form action={requestEmailChangeCode} className="mt-3">
                  <button type="submit" className="inline-flex h-10 items-center rounded-full border border-line px-4 text-xs font-semibold text-ink transition-colors hover:border-ink">
                    Send email-change verification code
                  </button>
                </form>
                {reauthSent && !emailChangeSent && (
                  <form action={changeEmail} className="mt-4 space-y-3 rounded-[var(--radius-sm)] border border-line bg-surface-variant/50 p-4">
                    <label className="block">
                      <span className="mb-1.5 block text-sm font-medium text-ink">New email address</span>
                      <input name="newEmail" type="email" autoComplete="email" required className={fieldClass} />
                    </label>
                    <label className="block">
                      <span className="mb-1.5 block text-sm font-medium text-ink">Six-digit code</span>
                      <input name="nonce" type="text" inputMode="numeric" autoComplete="one-time-code" pattern="[0-9]{6}" maxLength={6} required className={fieldClass} />
                    </label>
                    <button type="submit" className="inline-flex h-10 items-center rounded-full bg-accent px-4 text-xs font-semibold text-on-accent hover:bg-accent-hover">
                      Continue email change
                    </button>
                  </form>
                )}
              </div>
              <button
                type="submit"
                className="inline-flex h-11 items-center rounded-full bg-accent px-5 text-sm font-semibold text-on-accent transition-colors hover:bg-accent-hover focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent focus-visible:ring-offset-2"
              >
                Save details
              </button>
            </form>
          </section>

          <section className="rounded-[var(--radius)] border border-line bg-surface p-6 shadow-[0_8px_28px_rgba(48,35,24,0.035)]">
            <h2 className="font-display text-xl text-heading">Password</h2>
            <p className="mt-1 text-sm text-muted">
              Choose a password with at least 8 characters.
            </p>
            <form action={changePassword} className="mt-5 space-y-4">
              <label className="block">
                <span className="mb-1.5 block text-sm font-medium text-ink">Current password *</span>
                <input
                  name="currentPassword"
                  type="password"
                  autoComplete="current-password"
                  required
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
                className="inline-flex h-11 items-center rounded-full border border-line px-5 text-sm font-semibold text-ink transition-colors hover:border-ink hover:bg-ink hover:text-bg focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent focus-visible:ring-offset-2"
              >
                Update password
              </button>
            </form>
            <p className="mt-4 text-xs leading-5 text-muted-2">
              If you normally sign in with Google or Apple, use the{' '}
              <Link href="/forgot-password" className="font-semibold text-accent underline-offset-4 hover:underline">
                email password-reset link
              </Link>{' '}
              to set or change a password.
            </p>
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
