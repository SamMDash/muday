'use server';

import { redirect } from 'next/navigation';
import { revalidatePath } from 'next/cache';
import { createClient } from '@/lib/supabase/server';

export async function updateProfile(formData: FormData) {
  const fullName = String(formData.get('fullName') ?? '').trim();
  const phone = String(formData.get('phone') ?? '').trim();

  if (fullName.length < 2) {
    redirect('/account/settings?error=Enter%20your%20full%20name.');
  }
  if (phone && !/^\+?[0-9\s-]{7,20}$/.test(phone)) {
    redirect('/account/settings?error=Enter%20a%20valid%20phone%20number.');
  }

  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=/account/settings');

  const { error: profileError } = await supabase
    .from('profiles')
    .update({ name: fullName, phone_number: phone || null })
    .eq('id', user.id);

  if (profileError) {
    console.error('account profile update failed:', profileError.message);
    redirect('/account/settings?error=' + encodeURIComponent('Your profile could not be updated. Please try again.'));
  }

  const { error: metadataError } = await supabase.auth.updateUser({ data: { full_name: fullName } });
  if (metadataError) {
    console.error('account metadata update failed:', metadataError.message);
  }

  revalidatePath('/account');
  redirect('/account/settings?saved=1');
}

export async function changePassword(formData: FormData) {
  const current = String(formData.get('currentPassword') ?? '');
  const next = String(formData.get('newPassword') ?? '');
  const confirm = String(formData.get('confirmPassword') ?? '');

  if (next.length < 8) {
    redirect('/account/settings?error=New%20password%20must%20be%20at%20least%208%20characters.');
  }
  if (next !== confirm) {
    redirect('/account/settings?error=The%20new%20passwords%20do%20not%20match.');
  }

  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user?.email) redirect('/login?next=/account/settings');

  const providers = Array.isArray(user.app_metadata?.providers)
    ? user.app_metadata.providers
    : [];
  const hasEmailPassword = providers.includes('email');

  if (!hasEmailPassword) {
    redirect('/forgot-password?error=' + encodeURIComponent(
      'For accounts created with Google or Apple, use the email reset link to set a password securely.',
    ));
  }

  if (!current) {
    redirect('/account/settings?error=' + encodeURIComponent('Enter your current password before changing it.'));
  }

  const { error: signInError } = await supabase.auth.signInWithPassword({
    email: user.email,
    password: current,
  });
  if (signInError) {
    redirect('/account/settings?error=' + encodeURIComponent('Your current password is incorrect.'));
  }

  const { error } = await supabase.auth.updateUser({ password: next });
  if (error) {
    console.error('account password update failed:', error.message);
    redirect('/account/settings?error=' + encodeURIComponent('Your password could not be updated. Please try again.'));
  }

  revalidatePath('/', 'layout');
  redirect('/account/settings?passwordChanged=1');
}
