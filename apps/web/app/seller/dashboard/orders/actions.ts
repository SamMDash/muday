'use server';

import { revalidatePath } from 'next/cache';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';

const fail = (message: string): never =>
  redirect('/seller/dashboard/orders?error=' + encodeURIComponent(message));

export async function updateSellerFulfillment(formData: FormData) {
  const fulfillmentId = String(formData.get('fulfillmentId') ?? '').trim();
  const status = String(formData.get('status') ?? '').trim().toLowerCase();
  const trackingNumber = String(formData.get('trackingNumber') ?? '').trim();
  const shippingCarrier = String(formData.get('shippingCarrier') ?? '').trim();
  const notes = String(formData.get('notes') ?? '').trim();

  if (!fulfillmentId || !['processing', 'shipped', 'delivered', 'cancelled'].includes(status)) {
    return fail('Choose a valid fulfillment update.');
  }
  if (status === 'shipped' && (!trackingNumber || !shippingCarrier)) {
    return fail('Enter both the delivery carrier and tracking number before marking an order as shipped.');
  }

  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=%2Fseller%2Fdashboard%2Forders');

  const { data: fulfillment, error: lookupError } = await supabase
    .from('seller_order_fulfillments_view')
    .select('fulfillment_id, seller_id, fulfillment_status, payment_method, is_paid')
    .eq('fulfillment_id', fulfillmentId)
    .maybeSingle();

  if (lookupError) {
    return fail('The order could not be verified. Please refresh and try again.');
  }
  if (!fulfillment || fulfillment.seller_id !== user.id) {
    return fail('That order could not be found in your seller account.');
  }

  const current = fulfillment.fulfillment_status;
  const canStartProcessing =
    status === 'processing' &&
    current === 'pending' &&
    (fulfillment.payment_method === 'direct' || fulfillment.is_paid === true);
  const canShip = status === 'shipped' && current === 'processing';
  const canDeliver = status === 'delivered' && current === 'shipped';
  const canCancel = status === 'cancelled' && current === 'processing';

  if (!canStartProcessing && !canShip && !canDeliver && !canCancel) {
    return fail('This order has changed or cannot make that status transition. Refresh and try again.');
  }

  const { error } = await supabase.rpc('update_seller_fulfillment_status', {
    p_fulfillment_id: fulfillmentId,
    p_status: status,
    ...(trackingNumber ? { p_tracking_number: trackingNumber } : {}),
    ...(shippingCarrier ? { p_shipping_carrier: shippingCarrier } : {}),
    ...(notes ? { p_notes: notes } : {}),
  });

  if (error) {
    console.error('seller fulfillment update failed:', error.message);
    return fail('The fulfillment update could not be saved. Refresh and try again.');
  }

  revalidatePath('/seller/dashboard');
  revalidatePath('/seller/dashboard/orders');
  revalidatePath('/orders');
  redirect('/seller/dashboard/orders?updated=1');
}


export async function confirmDirectSettlement(formData: FormData) {
  const fulfillmentId = String(formData.get('fulfillmentId') ?? '').trim();
  const method = String(formData.get('method') ?? '').trim().toLowerCase();
  const reference = String(formData.get('reference') ?? '').trim();
  const notes = String(formData.get('notes') ?? '').trim();
  if (!fulfillmentId || !['cash', 'bank_transfer', 'telebirr', 'mobile_money', 'other'].includes(method)) {
    return fail('Choose a valid direct-payment method.');
  }
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=%2Fseller%2Fdashboard%2Forders');
  const { data, error } = await supabase.rpc('confirm_direct_settlement', {
    p_fulfillment_id: fulfillmentId,
    p_method: method,
    p_reference: reference || null,
    p_notes: notes || null,
  });
  if (error || !data?.success) {
    console.error('direct settlement confirmation failed:', error?.message ?? 'No success result');
    return fail('Direct settlement could not be recorded. Verify the payment details and try again.');
  }
  revalidatePath('/seller/dashboard/orders');
  revalidatePath('/orders');
  redirect('/seller/dashboard/orders?settlement=confirmed');
}

export async function reviewOrderReturn(formData: FormData) {
  const returnId = String(formData.get('returnId') ?? '').trim();
  const decision = String(formData.get('decision') ?? '').trim().toLowerCase();
  const response = String(formData.get('response') ?? '').trim();
  if (!returnId || !['approved', 'rejected'].includes(decision)) return fail('Choose a valid return decision.');
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=%2Fseller%2Fdashboard%2Forders');
  const { error } = await supabase.rpc('review_order_return', {
    p_return_id: returnId,
    p_decision: decision,
    p_response: response || null,
  });
  if (error) {
    console.error('seller return review failed:', error.message);
    return fail('The return decision could not be saved. Refresh and try again.');
  }
  revalidatePath('/seller/dashboard/orders');
  revalidatePath('/orders');
  redirect('/seller/dashboard/orders?return=updated');
}

export async function restockOrderReturn(formData: FormData) {
  const returnId = String(formData.get('returnId') ?? '').trim();
  if (!returnId) return fail('The return request could not be identified.');
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=%2Fseller%2Fdashboard%2Forders');
  const { error } = await supabase.rpc('restock_received_order_return', { p_return_id: returnId });
  if (error) {
    console.error('seller return restock failed:', error.message);
    return fail('Returned items could not be restocked. Refresh and try again.');
  }
  revalidatePath('/seller/dashboard/orders');
  revalidatePath('/orders');
  redirect('/seller/dashboard/orders?return=restocked');
}
