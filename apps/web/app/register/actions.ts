'use server';

import { redirect } from 'next/navigation';
import { revalidatePath } from 'next/cache';
import { createClient } from '@/lib/supabase/server';
import { safeInternalPath } from '@/lib/safe-redirect';
import { getSiteOrigin } from '@/lib/site-origin';

export async function resendConfirmation(formData: FormData) {
  const email = String(formData.get('email') ?? '').trim().toLowerCase();
  const next = safeInternalPath(String(formData.get('next') ?? '/account'));

  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    redirect('/register?sent=1&error=' + encodeURIComponent('Enter a valid email address.'));
  }

  const origin = getSiteOrigin();
  if (!origin) {
    redirect('/register?sent=1&error=' + encodeURIComponent('The account confirmation URL is not configured.'));
  }
  const callbackUrl = new URL('/auth/callback', origin);
  callbackUrl.searchParams.set('next', next);

  const supabase = await createClient();
  const { error } = await supabase.auth.resend({
    type: 'signup',
    email,
    options: { emailRedirectTo: callbackUrl.toString() },
  });
  if (error) {
    // Keep the result identical for unknown, confirmed and rate-limited accounts.
    console.error('signup confirmation resend failed:', error.code ?? 'auth_error');
  }

  redirect('/register?sent=1&resent=1');
}

export async function signUp(formData: FormData) {
  const name = String(formData.get('name') ?? '').trim();
  const email = String(formData.get('email') ?? '').trim();
  const password = String(formData.get('password') ?? '');
  const confirm = String(formData.get('confirm') ?? '');
  const next = safeInternalPath(String(formData.get('next') ?? '/account'));

  if (!name || !email || !password) {
    redirect('/register?error=' + encodeURIComponent('Fill in your name, email and password.'));
  }
  if (password.length < 8) {
    redirect('/register?error=' + encodeURIComponent('Use at least 8 characters for your password.'));
  }
  if (password !== confirm) {
    redirect('/register?error=' + encodeURIComponent('Your passwords do not match.'));
  }

  const origin = process.env.NEXT_PUBLIC_SITE_URL ?? '';
  if (!origin) redirect('/register?error=' + encodeURIComponent('The account confirmation URL is not configured.'));
  const callbackUrl = new URL('/auth/callback', origin);
  callbackUrl.searchParams.set('next', next);
  const supabase = await createClient();
  const { data, error } = await supabase.auth.signUp({
    email,
    password,
    options: {
      data: { name },
      emailRedirectTo: callbackUrl.toString(),
    },
  });

  if (error) {
    console.error('account signup failed:', error.code ?? 'auth_error');
    redirect('/register?error=' + encodeURIComponent(
      'We could not create the account with those details. If you already have an account, sign in or reset your password.',
    ));
  }

  if (data.session) {
    revalidatePath('/', 'layout');
    redirect(next);
  }

  redirect('/register?sent=1');
}
