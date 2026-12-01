'use server';

import { redirect } from 'next/navigation';
import { revalidatePath } from 'next/cache';
import { createClient } from '@/lib/supabase/server';

export async function updatePassword(formData: FormData) {
  const password = String(formData.get('password') ?? '');
  const confirm = String(formData.get('confirm') ?? '');

  if (password.length < 8) {
    redirect('/reset-password?error=' + encodeURIComponent('Use at least 8 characters.'));
  }
  if (password !== confirm) {
    redirect('/reset-password?error=' + encodeURIComponent('The two passwords do not match.'));
  }

  const supabase = await createClient();
  const { error } = await supabase.auth.updateUser({ password });

  if (error) {
    redirect('/reset-password?error=' + encodeURIComponent(error.message));
  }

  revalidatePath('/', 'layout');
  redirect('/account?reset=1');
}
