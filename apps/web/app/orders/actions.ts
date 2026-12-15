'use server';

import { revalidatePath } from 'next/cache';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';

export async function cancelOrder(formData: FormData) {
  const orderId = String(formData.get('orderId') ?? '');
  if (!orderId) redirect('/orders');

  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=/orders');

  const { data: cancelledOrder, error } = await supabase
    .from('orders')
    .update({ status: 'cancelled' })
    .eq('id', orderId)
    .eq('user_id', user.id)
    .eq('status', 'pending')
    .select('id')
    .maybeSingle();

  if (error || !cancelledOrder) {
    console.error('cancel order failed:', error?.message ?? 'No pending order was updated');
    redirect(`/orders/${orderId}?error=${encodeURIComponent('We could not cancel this order. Contact support.')}`);
  }

  revalidatePath('/orders');
  revalidatePath(`/orders/${orderId}`);
  redirect(`/orders/${orderId}?cancelled=1`);
}