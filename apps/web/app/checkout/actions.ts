'use server';

import { redirect } from 'next/navigation';
import { revalidatePath } from 'next/cache';
import { createClient } from '@/lib/supabase/server';
import { DELIVERY_ZONES, deliveryFee } from '@/lib/shop';
import { canAccessFullBuyerExperience } from '@/lib/membership';

type IncomingLine = {
  id?: unknown;
  quantity?: unknown;
};

export async function placeOrder(formData: FormData) {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();

  if (!user) {
    redirect('/login?next=/checkout&error=' + encodeURIComponent('Sign in to place your order.'));
  }

  if (!(await canAccessFullBuyerExperience(supabase, user.id))) {
    redirect('/membership-required?next=/checkout');
  }

  const back = (message: string) =>
    redirect('/checkout?error=' + encodeURIComponent(message));

  let parsedLines: unknown;
  try {
    parsedLines = JSON.parse(String(formData.get('lines') ?? '[]'));
  } catch {
    return back('Your bag could not be read. Refresh the page and try again.');
  }

  if (!Array.isArray(parsedLines) || parsedLines.length === 0) {
    return back('Your bag is empty. Add a piece before checking out.');
  }

  const quantitiesById = new Map<string, number>();
  for (const entry of parsedLines) {
    if (!entry || typeof entry !== 'object') {
      return back('Your bag contains an invalid item. Refresh it and try again.');
    }

    const line = entry as IncomingLine;
    const id = typeof line.id === 'string' ? line.id.trim() : '';
    const quantity = Number(line.quantity);
    if (!id || !Number.isInteger(quantity) || quantity < 1 || quantity > 99) {
      return back('Your bag contains an invalid quantity. Update it and try again.');
    }

    const combinedQuantity = (quantitiesById.get(id) ?? 0) + quantity;
    if (combinedQuantity > 99) {
      return back('A piece cannot be ordered in a quantity greater than 99.');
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
  const zone = DELIVERY_ZONES.some((entry) => entry.value === zoneInput) ? zoneInput : 'addis';
  const paymentMethod = String(formData.get('payment') ?? 'direct');
  const productPaymentsEnabled =
    process.env.PRODUCT_PAYMENTS_ENABLED === 'true' &&
    process.env.STRIPE_ENABLED === 'true';

  if (!fullName || !phone || !addressLine || !city || !region) {
    return back('Add your name, phone, city, region and street address so the courier can reach you.');
  }
  if (!['direct', 'card'].includes(paymentMethod)) {
    return back('Choose direct seller-arranged payment or an available online payment method.');
  }
  if (paymentMethod === 'card' && !productPaymentsEnabled) {
    return back('Online product payments are not enabled. Please arrange payment directly with the seller.');
  }

  const { data: products, error: productError } = await supabase
    .from('products')
    .select('id, name, price, currency, images, slug, status, count_in_stock')
    .in(
      'id',
      requested.map((line) => line.id),
    );

  if (productError) {
    console.error('checkout product lookup failed:', productError.message);
    return back('We could not confirm your pieces. Try again in a moment.');
  }

  const confirmedProducts = products ?? [];
  const byId = new Map(confirmedProducts.map((product) => [product.id, product]));
  const orderCurrency = String(confirmedProducts[0]?.currency ?? 'ETB').toUpperCase();
  const hasMixedCurrencies = confirmedProducts.some(
    (product) => String(product.currency ?? 'ETB').toUpperCase() !== orderCurrency,
  );
  if (hasMixedCurrencies) {
    return back('Your bag contains products priced in different currencies. Place separate orders for each currency.');
  }
  if (
    paymentMethod === 'card' &&
    !['USD', 'EUR', 'GBP', 'CAD'].includes(orderCurrency)
  ) {
    return back('Card checkout currently supports USD, EUR, GBP and CAD only. Choose direct seller-arranged payment for this order.');
  }

  const unavailable = requested.some((line) => {
    const product = byId.get(line.id);
    return !product || product.status !== 'approved';
  });
  if (unavailable) {
    return back('One or more pieces are no longer available. Review your bag and try again.');
  }

  const insufficientStock = requested.find((line) => {
    const product = byId.get(line.id)!;
    const available = Number(product.count_in_stock ?? 0);
    return !Number.isFinite(available) || available < line.quantity;
  });
  if (insufficientStock) {
    const product = byId.get(insufficientStock.id)!;
    const available = Math.max(0, Number(product.count_in_stock ?? 0) || 0);
    return back(
      available === 0
        ? `${product.name} is out of stock. Remove it from your bag to continue.`
        : `Only ${available} of ${product.name} remain. Update the quantity to continue.`,
    );
  }

  const invalidPrice = requested.some((line) => {
    const price = Number(byId.get(line.id)!.price);
    return !Number.isFinite(price) || price < 0;
  });
  if (invalidPrice) {
    return back('A piece has an invalid price. Contact the seller before placing this order.');
  }

  const orderItems = requested.map((line) => {
    const product = byId.get(line.id)!;
    const images = Array.isArray(product.images) ? product.images : [];
    return {
      id: product.id,
      name: product.name,
      qty: line.quantity,
      image: images[0] ?? null,
      price: Number(product.price),
      currency: orderCurrency,
      product: product.slug ? `/product/${product.slug}` : `/product/${product.id}`,
    };
  });

  const subtotal = orderItems.reduce((total, item) => total + item.price * item.qty, 0);
  const fee = deliveryFee(subtotal, zone as (typeof DELIVERY_ZONES)[number]['value']);
  const total = subtotal + fee;

  const { data: order, error: orderError } = await supabase
    .from('orders')
    .insert({
      user_id: user.id,
      order_items: orderItems,
      shipping_address: {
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
      },
      payment_method: paymentMethod,
      currency: orderCurrency,
      total_price: total,
      tax_price: 0,
      is_paid: false,
      status: 'pending',
    })
    .select('id')
    .single();

  if (orderError || !order) {
    console.error('order insert failed:', orderError?.message);
    return back('We could not place the order. Please try again.');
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

  if (paymentMethod === 'card') {
    const { data: checkout, error: checkoutError } = await supabase.functions.invoke(
      'stripe-payment',
      { body: { action: 'create-checkout-session', orderId: order.id } },
    );

    const checkoutUrl =
      checkout && typeof checkout.url === 'string' ? checkout.url : null;
    if (checkoutError || !checkoutUrl || !/^https:\/\/checkout\.stripe\.com\//.test(checkoutUrl)) {
      console.error('Stripe Checkout session creation failed:', checkoutError?.message);
      return back('We could not start secure card checkout. Your order is still unpaid; please retry or arrange payment directly with the seller.');
    }

    redirect(checkoutUrl);
  }

  revalidatePath('/orders');
  redirect(`/orders/${order.id}?placed=1`);
}
