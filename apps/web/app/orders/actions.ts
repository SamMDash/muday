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

export async function requestOrderReturn(formData: FormData) {
  const orderId = String(formData.get('orderId') ?? '').trim();
  const fulfillmentId = String(formData.get('fulfillmentId') ?? '').trim();
  const productId = String(formData.get('productId') ?? '').trim();
  const quantity = Number(formData.get('quantity'));
  const reason = String(formData.get('reason') ?? '').trim();
  const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
  if (!uuid.test(orderId) || !uuid.test(fulfillmentId) || !uuid.test(productId) ||
      !Number.isInteger(quantity) || quantity < 1 || quantity > 99 || !reason || reason.length > 2000) {
    redirect(`/orders/${orderId}?error=${encodeURIComponent('Enter a valid return quantity and reason.')}`);
  }
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect(`/login?next=${encodeURIComponent(`/orders/${orderId}`)}`);
  const { error } = await supabase.rpc('request_order_return', {
    p_fulfillment_id: fulfillmentId,
    p_items: [{ product_id: productId, quantity }],
    p_reason: reason,
  });
  if (error) {
    console.error('order return request failed:', error.message);
    redirect(`/orders/${orderId}?error=${encodeURIComponent('Your return request could not be submitted. Please try again or contact support.')}`);
  }
  revalidatePath('/orders');
  revalidatePath(`/orders/${orderId}`);
  redirect(`/orders/${orderId}?return_requested=1`);
}
