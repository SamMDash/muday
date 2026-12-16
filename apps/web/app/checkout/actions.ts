'use server';

import { redirect } from 'next/navigation';
import { revalidatePath } from 'next/cache';
import { createClient } from '@/lib/supabase/server';
import { DELIVERY_ZONES } from '@/lib/shop';
import { canAccessFullBuyerExperience } from '@/lib/membership';

type IncomingLine = {
  id?: unknown;
  quantity?: unknown;
};

const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export async function placeOrder(formData: FormData) {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();

  if (!user) {
    redirect('/login?next=/checkout&error=' + encodeURIComponent('Sign in to place your order.'));
  }

  const back = (message: string) =>
    redirect('/checkout?error=' + encodeURIComponent(message));

  if (!(await canAccessFullBuyerExperience(supabase, user.id))) {
    redirect('/membership-required?next=/checkout');
  }

  let parsedLines: unknown;
  try {
    parsedLines = JSON.parse(String(formData.get('lines') ?? '[]'));
  } catch {
    return back('Your bag could not be read. Refresh the page and try again.');
  }

  if (!Array.isArray(parsedLines) || parsedLines.length === 0 || parsedLines.length > 50) {
    return back('Your bag is empty or contains too many items. Review it and try again.');
  }

  const quantitiesById = new Map<string, number>();
  for (const entry of parsedLines) {
    if (!entry || typeof entry !== 'object') {
      return back('Your bag contains an invalid item. Refresh it and try again.');
    }

    const line = entry as IncomingLine;
    const id = typeof line.id === 'string' ? line.id.trim() : '';
    const quantity = Number(line.quantity);
    if (!UUID_PATTERN.test(id) || !Number.isInteger(quantity) || quantity < 1 || quantity > 99) {
      return back('Your bag contains an invalid product or quantity. Update it and try again.');
    }

    const combinedQuantity = (quantitiesById.get(id) ?? 0) + quantity;
    if (combinedQuantity > 99) {
      return back('A piece cannot be ordered in a combined quantity greater than 99.');
    }
    quantitiesById.set(id, combinedQuantity);
  }

  const requested = Array.from(quantitiesById, ([id, quantity]) => ({ id, quantity }));

  const fullName = String(formData.get('fullName') ?? '').trim();
  const phone = String(formData.get('phone') ?? '').trim();
  const addressLine = String(formData.get('address') ?? '').trim();
  const addressLine2 = String(formData.get('address2') ?? '').trim();
  const postalCode = String(formData.get('postalCode') ?? '').trim();
  const addressId = String(formData.get('addressId') ?? '').trim();
  const city = String(formData.get('city') ?? '').trim();
  const region = String(formData.get('region') ?? '').trim();
  const notes = String(formData.get('notes') ?? '').trim();
  const zoneInput = String(formData.get('zone') ?? 'addis');
  const zone = DELIVERY_ZONES.find((entry) => entry.value === zoneInput)?.value;

  const paymentMethod = String(formData.get('payment') ?? 'direct');
  const requestId = String(formData.get('requestId') ?? '').trim();

  if (!fullName || !phone || !addressLine || !city || !region) {
    return back('Add your name, phone, city, region and street address so the courier can reach you.');
  }
  if (!zone) {
    return back('Select a valid delivery area.');
  }
  if (paymentMethod !== 'direct') {
    return back('Online product payments are not enabled. Please arrange payment directly with the seller.');
  }
  if (!UUID_PATTERN.test(requestId)) {
    return back('Your checkout session expired. Refresh the page and try again.');
  }

  const shippingAddress = {
    full_name: fullName,
    phone_number: phone,
    address_line1: addressLine,
    address_line2: addressLine2 || null,
    delivery_notes: notes || null,
    city,
    state: region,
    postal_code: postalCode || '0000',
    country: 'Ethiopia',
    delivery_zone: zone,
  };

  // The database is authoritative for prices, currency, stock, shipping fees,
  // membership eligibility, order snapshots and inventory reservation.
  const { data: rpcResult, error: orderError } = await supabase.rpc('create_order_with_inventory', {
    p_lines: requested,
    p_shipping_address: shippingAddress,
    p_delivery_zone: zone,
    p_payment_method: 'direct',
    p_idempotency_key: requestId,
  });

  if (orderError || !rpcResult) {
    const message = orderError?.message ?? '';
    console.error('secure order creation failed:', message);

    if (message.includes('OUT_OF_STOCK')) {
      return back('One or more pieces no longer have enough stock. Update your bag and try again.');
    }
    if (message.includes('PRODUCT_UNAVAILABLE')) {
      return back('One or more pieces are no longer available. Review your bag and try again.');
    }
    if (message.includes('MEMBERSHIP_REQUIRED')) {
      redirect('/membership-required?next=/checkout');
    }
    if (message.includes('ADDRESS_REQUIRED')) {
      return back('Add a saved delivery address or complete the delivery details before ordering.');
    }
    if (message.includes('MIXED_CURRENCIES')) {
      return back('Your bag contains products priced in different currencies. Place separate orders for each currency.');
    }
    if (message.includes('SELF_PURCHASE_NOT_ALLOWED')) {
      return back('You cannot place an order for a product sold by your own account.');
    }
    if (message.includes('INTERNATIONAL_SHIPPING_UNAVAILABLE')) {
      return back('Checkout currently supports delivery addresses in Ethiopia only.');
    }
    return back('We could not place the order. Please refresh your bag and try again.');
  }

  const result = rpcResult as { order_id?: string };
  const orderId = typeof result.order_id === 'string' ? result.order_id : '';
  if (!UUID_PATTERN.test(orderId)) {
    return back('The order could not be confirmed. Please check your orders before retrying.');
  }

  const addressRecord = {
    user_id: user.id,
    full_name: fullName,
    phone_number: phone,
    address_line1: addressLine,
    address_line2: addressLine2 || null,
    city,
    state: region,
    postal_code: postalCode || null,
    country: 'Ethiopia',
  };

  if (addressId) {
    const { data: selectedAddress } = await supabase
      .from('addresses')
      .select('id')
      .eq('id', addressId)
      .eq('user_id', user.id)
      .maybeSingle();

    if (selectedAddress?.id) {
      await supabase.from('addresses').update(addressRecord).eq('id', selectedAddress.id);
    } else {
      const { data: defaultAddress } = await supabase
        .from('addresses')
        .select('id')
        .eq('user_id', user.id)
        .eq('is_default', true)
        .maybeSingle();
      if (defaultAddress?.id) {
        await supabase.from('addresses').update(addressRecord).eq('id', defaultAddress.id);
      } else {
        await supabase.from('addresses').insert({ ...addressRecord, is_default: true });
      }
    }
  } else {
    const { data: defaultAddress } = await supabase
      .from('addresses')
      .select('id')
      .eq('user_id', user.id)
      .eq('is_default', true)
      .maybeSingle();
    if (defaultAddress?.id) {
      await supabase.from('addresses').update(addressRecord).eq('id', defaultAddress.id);
    } else {
      await supabase.from('addresses').insert({ ...addressRecord, is_default: true });
    }
  }

  revalidatePath('/orders');
  redirect(`/orders/${orderId}?placed=1`);
}
