'use server';

import { revalidatePath } from 'next/cache';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';

export async function updateScreenshotProtection(formData: FormData) {
  const enabled = String(formData.get('enabled') ?? '') === 'true';
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();

  if (!user) redirect('/login?next=%2Fadmin%2Ftools');

  const { data: profile, error: profileError } = await supabase
    .from('profiles')
    .select('role')
    .eq('id', user.id)
    .maybeSingle();

  if (profileError || profile?.role !== 'admin') redirect('/');

  const { data, error } = await supabase
    .from('app_settings')
    .update({
      value: enabled,
      updated_at: new Date().toISOString(),
      updated_by: user.id,
    })
    .eq('key', 'screenshot_protection_enabled')
    .select('key')
    .maybeSingle();

  if (error || !data) {
    redirect('/admin/tools?error=' + encodeURIComponent('The screenshot policy could not be updated. Check administrator access and try again.'));
  }

  revalidatePath('/admin/tools');
  redirect('/admin/tools?updated=' + (enabled ? 'enabled' : 'disabled'));
}
