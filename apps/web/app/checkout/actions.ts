'use server';

import { redirect } from 'next/navigation';
import { revalidatePath } from 'next/cache';
import { createClient } from '@/lib/supabase/server';
import { canAccessFullBuyerExperience } from '@/lib/membership';
import { isUuid, normalizeCheckoutLines } from '@/lib/checkout-validation.mjs';

export async function placeOrder(formData: FormData) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=/checkout&error=' + encodeURIComponent('Sign in to place your order.'));
  const back = (message: string) => redirect('/checkout?error=' + encodeURIComponent(message));
  if (!(await canAccessFullBuyerExperience(supabase, user.id))) redirect('/membership-required?next=/checkout');

  let requested: ReturnType<typeof normalizeCheckoutLines>;
  try {
    requested = normalizeCheckoutLines(JSON.parse(String(formData.get('lines') ?? '[]')));
  } catch (error) {
    return back(error instanceof Error ? error.message : 'Your bag contains an invalid item. Refresh it and try again.');
  }
  const paymentMethod = String(formData.get('payment') ?? 'direct');
  const requestId = String(formData.get('requestId') ?? '').trim();
  if (paymentMethod !== 'direct') return back('Online product payments are not enabled. Please arrange payment directly with the seller.');
  if (!isUuid(requestId)) return back('Your checkout session expired. Refresh the page and try again.');

  const { data: rpcResult, error } = await supabase.rpc('create_order_with_inventory', {
    p_lines: requested,
    p_shipping_address: null,
    p_delivery_zone: null,
    p_payment_method: 'direct',
    p_idempotency_key: requestId,
  });
  if (error || !rpcResult) {
    const message = error?.message ?? '';
    console.error('secure order creation failed:', message);
    if (message.includes('OUT_OF_STOCK')) return back('One or more pieces no longer have enough stock. Update your bag and try again.');
    if (message.includes('PRODUCT_UNAVAILABLE')) return back('One or more pieces are no longer available. Review your bag and try again.');
    if (message.includes('MEMBERSHIP_REQUIRED')) redirect('/membership-required?next=/checkout');
    if (message.includes('MIXED_CURRENCIES')) return back('Your bag contains products priced in different currencies. Place separate orders for each currency.');
    if (message.includes('SELF_PURCHASE_NOT_ALLOWED')) return back('You cannot place an order for a product sold by your own account.');
    return back('We could not place the order. Please refresh your bag and try again.');
  }
  const orderId = typeof rpcResult.order_id === 'string' ? rpcResult.order_id : '';
  if (!isUuid(orderId)) return back('The order could not be confirmed. Please check your orders before retrying.');
  revalidatePath('/orders');
  redirect(`/orders/${orderId}?placed=1`);
}
