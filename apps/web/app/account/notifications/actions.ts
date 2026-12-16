'use server';

import { revalidatePath } from 'next/cache';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';

async function requireUser() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=/account/notifications');
  return { supabase, user };
}

export async function markNotificationRead(formData: FormData) {
  const { supabase, user } = await requireUser();
  const id = String(formData.get('id') ?? '').trim();
  if (!id) redirect('/account/notifications');

  const { error } = await supabase.from('notifications')
    .update({ is_read: true, read_at: new Date().toISOString() })
    .eq('id', id)
    .eq('user_id', user.id);
  if (error) redirect('/account/notifications?error=' + encodeURIComponent('The notification could not be updated.'));

  revalidatePath('/account/notifications');
  redirect('/account/notifications?updated=1');
}

function safeInternalHref(value: string) {
  const fallback = '/account/notifications';
  if (!value.startsWith('/') || value.startsWith('//') || value.includes('\\')) {
    return fallback;
  }

  try {
    const base = new URL('https://muday.invalid');
    const target = new URL(value, base);
    if (target.origin !== base.origin) return fallback;
    return `${target.pathname}${target.search}${target.hash}`;
  } catch {
    return fallback;
  }
}

export async function openNotification(formData: FormData) {
  const { supabase, user } = await requireUser();
  const id = String(formData.get('id') ?? '').trim();
  const requestedHref = String(formData.get('href') ?? '');
  const href = safeInternalHref(requestedHref);

  if (id) {
    const { error } = await supabase.from('notifications')
      .update({ is_read: true, read_at: new Date().toISOString() })
      .eq('id', id)
      .eq('user_id', user.id);
    if (error) redirect('/account/notifications?error=' + encodeURIComponent('The notification could not be opened.'));
  }

  revalidatePath('/account/notifications');
  redirect(href);
}

export async function markAllNotificationsRead() {
  const { supabase, user } = await requireUser();
  const { error } = await supabase.from('notifications')
    .update({ is_read: true, read_at: new Date().toISOString() })
    .eq('user_id', user.id)
    .or('is_read.eq.false,is_read.is.null');
  if (error) redirect('/account/notifications?error=' + encodeURIComponent('Notifications could not be marked as read.'));

  revalidatePath('/account/notifications');
  redirect('/account/notifications?updated=all');
}

export async function deleteNotification(formData: FormData) {
  const { supabase, user } = await requireUser();
  const id = String(formData.get('id') ?? '').trim();
  if (!id) redirect('/account/notifications');

  const { error } = await supabase.from('notifications')
    .delete()
    .eq('id', id)
    .eq('user_id', user.id);
  if (error) redirect('/account/notifications?error=' + encodeURIComponent('The notification could not be removed.'));

  revalidatePath('/account/notifications');
  redirect('/account/notifications?deleted=1');
}
