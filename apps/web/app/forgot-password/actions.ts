'use server';

import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';

export async function requestReset(formData: FormData) {
  const email = String(formData.get('email') ?? '').trim();
  if (!email) {
    redirect('/forgot-password?error=' + encodeURIComponent('Enter the email on your account.'));
  }

  // Never derive an auth redirect from an untrusted request Origin header.
  const configuredOrigin = process.env.NEXT_PUBLIC_SITE_URL ?? '';
  const redirectTo = (() => {
    try {
      const parsedOrigin = new URL(configuredOrigin);
      if (parsedOrigin.protocol !== 'https:' && parsedOrigin.hostname !== 'localhost') {
        return null;
      }
      return new URL('/auth/callback?next=/reset-password', parsedOrigin.origin).toString();
    } catch {
      return null;
    }
  })();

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
