'use server';

import { revalidatePath } from 'next/cache';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';

const fail = (message: string): never =>
  redirect('/seller/dashboard/products?error=' + encodeURIComponent(message));

export async function updateSellerProduct(formData: FormData) {
  const productId = String(formData.get('productId') ?? '').trim();
  const name = String(formData.get('name') ?? '').trim();
  const priceRaw = String(formData.get('price') ?? '').trim();
  const stockRaw = String(formData.get('stock') ?? '').trim();
  const price = Number(priceRaw);
  const stock = Number(stockRaw);

  if (!productId || !name || name.length > 200) fail('Enter a product name of up to 200 characters.');
  if (!priceRaw || !Number.isFinite(price) || price <= 0) fail('Enter a valid price greater than zero.');
  if (!/^\\d+$/.test(stockRaw) || !Number.isSafeInteger(stock) || stock < 0) {
    fail('Stock must be a whole number equal to or greater than zero.');
  }

  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=%2Fseller%2Fdashboard%2Fproducts');

  const { data: ownedProduct, error: lookupError } = await supabase
    .from('products')
    .select('id')
    .eq('id', productId)
    .eq('seller_id', user.id)
    .maybeSingle();

  if (lookupError || !ownedProduct) fail('That product could not be found in your seller account.');

  const { error } = await supabase
    .from('products')
    .update({ name, price, count_in_stock: stock })
    .eq('id', productId)
    .eq('seller_id', user.id);

  if (error) fail(error.message || 'The product could not be updated.');

  revalidatePath('/seller/dashboard');
  revalidatePath('/seller/dashboard/products');
  revalidatePath('/products');
  redirect('/seller/dashboard/products?updated=1');
}
