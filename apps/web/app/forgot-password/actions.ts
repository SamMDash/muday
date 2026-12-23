'use server';

import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { getSiteOrigin } from '@/lib/site-origin';

export async function requestReset(formData: FormData) {
  const email = String(formData.get('email') ?? '').trim();
  if (!email) {
    redirect('/forgot-password?error=' + encodeURIComponent('Enter the email on your account.'));
  }

  // Never derive an auth redirect from an untrusted request Origin header.
  const origin = getSiteOrigin();
  const redirectTo = origin
    ? new URL('/auth/callback?next=/reset-password', origin).toString()
    : null;

  if (!redirectTo) {
    redirect('/forgot-password?error=' + encodeURIComponent('The password-reset URL is not configured.'));
  }

  const supabase = await createClient();
  const { error } = await supabase.auth.resetPasswordForEmail(email, {
    redirectTo,
  });

  if (error) {
    // Keep the response indistinguishable for unknown accounts and delivery
    // failures so this endpoint cannot be used for account enumeration.
    console.error('password reset request failed:', error.code ?? 'auth_error');
  }

  redirect('/forgot-password?sent=1');
}
