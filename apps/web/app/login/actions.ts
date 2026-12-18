'use server';

import { redirect } from 'next/navigation';
import { revalidatePath } from 'next/cache';
import { headers } from 'next/headers';
import { createClient } from '@/lib/supabase/server';
import { safeInternalPath } from '@/lib/safe-redirect';

export async function signIn(formData: FormData) {
  const email = String(formData.get('email') ?? '').trim();
  const password = String(formData.get('password') ?? '');
  const next = safeInternalPath(String(formData.get('next') ?? '/account'));

  if (!email || !password) {
    redirect(`/login?error=${encodeURIComponent('Enter your email and password.')}`);
  }

  const supabase = await createClient();
  const { error } = await supabase.auth.signInWithPassword({ email, password });

  if (error) {
    redirect(`/login?error=${encodeURIComponent(error.message)}`);
  }

  revalidatePath('/', 'layout');
  redirect(next);
}

export async function signInWithProvider(formData: FormData) {
  const providerValue = String(formData.get('provider') ?? '');
  const provider = providerValue === 'google' || providerValue === 'apple'
    ? providerValue
    : null;
  const next = safeInternalPath(String(formData.get('next') ?? '/account'));

  if (!provider) {
    redirect('/login?error=' + encodeURIComponent('Choose a supported sign-in provider.'));
  }

  const requestHeaders = await headers();
  const origin = process.env.NEXT_PUBLIC_SITE_URL ?? requestHeaders.get('origin') ?? '';
  if (!origin) {
    redirect('/login?error=' + encodeURIComponent('The sign-in callback URL is not configured.'));
  }

  const supabase = await createClient();
  const callbackUrl = new URL('/auth/callback', origin);
  callbackUrl.searchParams.set('next', next);
  const { data, error } = await supabase.auth.signInWithOAuth({
    provider,
    options: { redirectTo: callbackUrl.toString() },
  });

  if (error || !data.url) {
    redirect('/login?error=' + encodeURIComponent(error?.message ?? 'Unable to start social sign-in.'));
  }

  redirect(data.url);
}

export async function signOut() {
  const supabase = await createClient();
  await supabase.auth.signOut();
  revalidatePath('/', 'layout');
  redirect('/');
}
