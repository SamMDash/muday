'use server';

import { redirect } from 'next/navigation';
import { revalidatePath } from 'next/cache';
import { headers } from 'next/headers';
import { createClient } from '@/lib/supabase/server';
import { safeInternalPath } from '@/lib/safe-redirect';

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

  const origin = process.env.NEXT_PUBLIC_SITE_URL ?? (await headers()).get('origin') ?? '';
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
    redirect('/register?error=' + encodeURIComponent(error.message));
  }

  if (data.session) {
    revalidatePath('/', 'layout');
    redirect(next);
  }

  redirect(
    '/register?sent=' + encodeURIComponent(email),
  );
}
