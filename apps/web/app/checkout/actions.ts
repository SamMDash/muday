'use server';

import { redirect } from 'next/navigation';
import { revalidatePath } from 'next/cache';
import { createClient } from '@/lib/supabase/server';
import { DELIVERY_ZONES, deliveryFee } from '@/lib/shop';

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

  const back = (message: string) =>
    redirect('/checkout?error=' + encodeURIComponent(message));

  let rawLines: IncomingLine[] = [];
  try {
    const parsed = JSON.parse(String(formData.get('lines') ?? '[]'));
    rawLines = Array.isArray(parsed) ? parsed : [];
  } catch {
    return back('Your bag could not be read. Refresh the page and try again.');
  }

  const requested = rawLines
    .map((line) => ({
      id: String(line.id ?? ''),
      quantity: Math.max(1, Math.min(99, Number(line.quantity) || 1)),
    }))
    .filter((line) => line.id.length > 0);

  if (requested.length === 0) {
    return back('Your bag is empty. Add a piece before checking out.');
  }

  const fullName = String(formData.get('fullName') ?? '').trim();
  const phone = String(formData.get('phone') ?? '').trim();
  const addressLine = String(formData.get('address') ?? '').trim();
  const city = String(formData.get('city') ?? '').trim();
  const notes = String(formData.get('notes') ?? '').trim();
  const zoneInput = String(formData.get('zone') ?? 'addis');
  const zone = DELIVERY_ZONES.some((entry) => entry.value === zoneInput) ? zoneInput : 'addis';
  const paymentMethod = String(formData.get('payment') ?? 'cod');

  if (!fullName || !phone || !addressLine || !city) {
    return back('Add your name, phone, city and street address so the courier can reach you.');
  }
  if (!['cod', 'bank_transfer'].includes(paymentMethod)) {
    return back('Choose cash on delivery or bank transfer.');
  }

  const { data: products, error: productError } = await supabase
    .from('products')
    .select('id, name, price, images, slug, is_active')
    .in(
      'id',
      requested.map((line) => line.id),
    );

  if (productError) {
    console.error('checkout product lookup failed:', productError.message);
    return back('We could not confirm your pieces. Try again in a moment.');
  }

  const byId = new Map((products ?? []).map((product) => [product.id, product]));
  const orderItems = requested.flatMap((line) => {
    const product = byId.get(line.id);
    if (!product || product.is_active === false) return [];
    const images = Array.isArray(product.images) ? product.images : [];
    return [
      {
        id: product.id,
        name: product.name,
        qty: line.quantity,
        image: images[0] ?? null,
        price: Number(product.price) || 0,
        product: product.slug ? `/product/${product.slug}` : `/product/${product.id}`,
      },
    ];
  });

  if (orderItems.length === 0) {
    return back('These pieces are no longer available. Review your bag and try again.');
  }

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
        delivery_notes: notes || null,
        city,
        country: 'Ethiopia',
        delivery_zone: zone,
      },
      payment_method: paymentMethod,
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
    address_line1: `${addressLine}${notes ? ` — ${notes}` : ''}`,
    city,
    state: city,
    postal_code: '0000',
    country: 'Ethiopia',
    is_default: true,
  };

  const { data: existingAddress } = await supabase
    .from('addresses')
    .select('id')
    .eq('user_id', user.id)
    .eq('is_default', true)
    .maybeSingle();

  if (existingAddress?.id) {
    await supabase.from('addresses').update(addressRecord).eq('id', existingAddress.id);
  } else {
    await supabase.from('addresses').insert(addressRecord);
  }

  revalidatePath('/orders');
  redirect(`/orders/${order.id}?placed=1`);
}
