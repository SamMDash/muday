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

  const { error: roleError } = await supabase
    .from('profiles')
    .update({ role })
    .eq('id', userId);

  if (roleError) fail('The account role could not be updated. Please try again.');

  if (role === 'seller') {
    const { data: profile, error: profileError } = await supabase
      .from('profiles')
      .select('name, display_name')
      .eq('id', userId)
      .maybeSingle();

    if (profileError) fail('The role was changed, but the seller profile could not be prepared.');
    const shopName = profile?.display_name?.trim() || profile?.name?.trim() || 'Unknown Shop';
    const sellerData = {
      id: userId,
      shop_name: shopName,
      business_name: shopName,
      is_verified: true,
      approval_status: 'approved',
      registration_type: 'admin-promoted',
    };

    const { data: existingSeller, error: lookupError } = await supabase
      .from('seller_profiles')
      .select('id')
      .eq('id', userId)
      .maybeSingle();

    if (lookupError) fail('The role was changed, but the seller profile could not be checked.');
    const sellerResult = existingSeller
      ? await supabase.from('seller_profiles').update(sellerData).eq('id', userId)
      : await supabase.from('seller_profiles').insert(sellerData);

    if (sellerResult.error) fail('The role was changed, but the seller profile could not be prepared.');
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
