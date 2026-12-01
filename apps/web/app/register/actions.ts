'use server';

import { redirect } from 'next/navigation';
import { revalidatePath } from 'next/cache';
import { headers } from 'next/headers';
import { createClient } from '@/lib/supabase/server';

export async function signUp(formData: FormData) {
  const name = String(formData.get('name') ?? '').trim();
  const email = String(formData.get('email') ?? '').trim();
  const password = String(formData.get('password') ?? '');

  if (!name || !email || !password) {
    redirect('/register?error=' + encodeURIComponent('Fill in your name, email and password.'));
  }
  if (password.length < 8) {
    redirect('/register?error=' + encodeURIComponent('Use at least 8 characters for your password.'));
  }

  const origin = (await headers()).get('origin') ?? '';
  const supabase = await createClient();
  const { data, error } = await supabase.auth.signUp({
    email,
    password,
    options: {
      data: { name },
      emailRedirectTo: `${origin}/auth/callback?next=/account`,
    },
  });

  if (error) {
    redirect('/register?error=' + encodeURIComponent(error.message));
  }

  if (data.session) {
    revalidatePath('/', 'layout');
    redirect('/account');
  }

  redirect(
    '/register?sent=' + encodeURIComponent(email),
  );
}
