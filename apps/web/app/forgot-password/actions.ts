'use server';

import { redirect } from 'next/navigation';
import { headers } from 'next/headers';
import { createClient } from '@/lib/supabase/server';

export async function requestReset(formData: FormData) {
  const email = String(formData.get('email') ?? '').trim();
  if (!email) {
    redirect('/forgot-password?error=' + encodeURIComponent('Enter the email on your account.'));
  }

  const requestOrigin = (await headers()).get('origin') ?? '';
  const configuredOrigin = process.env.NEXT_PUBLIC_SITE_URL ?? requestOrigin;
  let redirectTo: string;
  try {
    const parsedOrigin = new URL(configuredOrigin);
    if (parsedOrigin.protocol !== 'https:' && parsedOrigin.hostname !== 'localhost') {
      redirect('/forgot-password?error=' + encodeURIComponent('The password-reset URL is not configured correctly.'));
    }
    redirectTo = new URL('/auth/callback?next=/reset-password', parsedOrigin.origin).toString();
  } catch {
    redirect('/forgot-password?error=' + encodeURIComponent('The password-reset URL is not configured.'));
  }

  const supabase = await createClient();
  const { error } = await supabase.auth.resetPasswordForEmail(email, {
    redirectTo,
  });

  if (error) {
    redirect('/forgot-password?error=' + encodeURIComponent(error.message));
  }

  redirect('/forgot-password?sent=1');
}
