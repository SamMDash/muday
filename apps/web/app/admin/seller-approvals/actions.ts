'use server';

import { revalidatePath } from 'next/cache';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';

const fail = (message: string): never =>
  redirect('/admin/seller-approvals?error=' + encodeURIComponent(message));

export async function updateSellerApplicationStatus(formData: FormData) {
  const sellerId = String(formData.get('sellerId') ?? '').trim();
  const status = String(formData.get('status') ?? '').trim().toLowerCase();

  if (!sellerId) fail('The seller application could not be identified.');
  if (!['pending', 'approved', 'rejected'].includes(status)) {
    fail('Choose a valid seller application status.');
  }

  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=%2Fadmin%2Fseller-approvals');

  const { data: profile, error: profileError } = await supabase
    .from('profiles')
    .select('role')
    .eq('id', user.id)
    .maybeSingle();

  if (profileError || profile?.role !== 'admin') {
    redirect('/');
  }

  const { data, error } = await supabase
    .from('seller_profiles')
    .update({
      approval_status: status,
      is_verified: status === 'approved',
    })
    .eq('id', sellerId)
    .eq('registration_type', 'self-registered')
    .select('id')
    .maybeSingle();

  if (error || !data) {
    fail('The seller application was not updated. Refresh the page and try again.');
  }

  revalidatePath('/admin/seller-approvals');
  revalidatePath('/seller/dashboard');
  revalidatePath('/sellers');
  redirect('/admin/seller-approvals?updated=' + status);
}
