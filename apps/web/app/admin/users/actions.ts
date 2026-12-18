'use server';

import { revalidatePath } from 'next/cache';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';

const fail = (message: string): never =>
  redirect('/admin/users?error=' + encodeURIComponent(message));

async function requireAdmin() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=%2Fadmin%2Fusers');

  const { data: profile, error } = await supabase
    .from('profiles')
    .select('role')
    .eq('id', user.id)
    .maybeSingle();

  if (error || profile?.role !== 'admin') redirect('/');
  return { supabase, user };
}

export async function updateAdminManagedUserRole(formData: FormData) {
  const userId = String(formData.get('userId') ?? '').trim();
  const role = String(formData.get('role') ?? '').trim().toLowerCase();
  if (!userId) fail('The selected account could not be identified.');
  if (!['buyer', 'seller', 'admin'].includes(role)) {
    fail('Choose a valid account role.');
  }

  const { supabase, user } = await requireAdmin();
  if (user.id === userId) fail('You cannot change the role of your own administrator account.');

  const { data: roleData, error: roleError } = await supabase.rpc(
    'admin_update_user_role',
    {
      p_user_id: userId,
      p_role: role,
      p_mark_verified: true,
    },
  );
  const roleResult = roleData && typeof roleData === 'object'
    ? roleData as { success?: boolean }
    : {};
  if (roleError || roleResult.success !== true) {
    fail('The account role could not be updated. Please try again.');
  }

  revalidatePath('/admin/users');
  revalidatePath('/admin/seller-approvals');
  revalidatePath('/seller/dashboard');
  revalidatePath('/sellers');
  redirect('/admin/users?updated=role');
}

export async function deleteAdminManagedUser(formData: FormData) {
  const userId = String(formData.get('userId') ?? '').trim();
  if (!userId) fail('The selected account could not be identified.');

  const { supabase, user } = await requireAdmin();
  if (user.id === userId) fail('You cannot delete your own administrator account.');

  const { data, error } = await supabase.functions.invoke('delete-account', {
    body: { userId },
  });

  const payload = data && typeof data === 'object'
    ? data as { success?: boolean; error?: string }
    : {};

  if (error || payload.success !== true) {
    fail(payload.error || 'The account could not be deleted. Please try again.');
  }

  revalidatePath('/admin/users');
  revalidatePath('/admin/seller-approvals');
  revalidatePath('/sellers');
  redirect('/admin/users?updated=deleted');
}
