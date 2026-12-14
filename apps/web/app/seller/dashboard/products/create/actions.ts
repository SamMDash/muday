'use server';

import { randomUUID } from 'node:crypto';
import { revalidatePath } from 'next/cache';
import { redirect } from 'next/navigation';
import { CATEGORIES, PRODUCT_SUBCATEGORIES } from '@/lib/catalogue';
import { createClient } from '@/lib/supabase/server';

const fail = (message: string): never =>
  redirect('/seller/dashboard/products/create?error=' + encodeURIComponent(message));

const MAX_IMAGE_BYTES = 3 * 1024 * 1024;
const IMAGE_TYPES = new Set(['image/jpeg', 'image/png', 'image/webp', 'image/avif']);

async function uploadProductImage(file: File): Promise<string> {
  if (!file.size || file.size > MAX_IMAGE_BYTES || !IMAGE_TYPES.has(file.type)) {
    throw new Error('Product photos must be JPG, PNG, WebP or AVIF and no larger than 3 MB each.');
  }
  const cloudName = process.env.CLOUDINARY_CLOUD_NAME ?? 'djqujq4oj';
  const uploadPreset = process.env.CLOUDINARY_UPLOAD_PRESET ?? 'zemen_products';
  const payload = new FormData();
  payload.set('file', file);
  payload.set('upload_preset', uploadPreset);
  payload.set('folder', 'muday/products');
  const response = await fetch(`https://api.cloudinary.com/v1_1/${cloudName}/image/upload`, {
    method: 'POST',
    body: payload,
    cache: 'no-store',
  });
  const result = await response.json() as { secure_url?: string; error?: { message?: string } };
  if (!response.ok || !result.secure_url) {
    throw new Error(result.error?.message || 'A product photo could not be uploaded.');
  }
  return result.secure_url;
}

function makeSlug(value: string) {
  const base = value.toLowerCase().normalize('NFKD')
    .replace(/[\u0300-\u036f]/g, '')
    .replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '').slice(0, 70);
  return `${base || 'product'}-${randomUUID().slice(0, 8)}`;
}

export async function createSellerProduct(formData: FormData) {
  const name = String(formData.get('name') ?? '').trim();
  const description = String(formData.get('description') ?? '').trim();
  const brand = String(formData.get('brand') ?? '').trim();
  const category = String(formData.get('category') ?? '').trim().toUpperCase();
  const manufacturer = String(formData.get('manufacturer') ?? '').trim();
  const priceRaw = String(formData.get('price') ?? '').trim();
  const stockRaw = String(formData.get('stock') ?? '').trim();
  const currency = String(formData.get('currency') ?? 'ETB').trim().toUpperCase();
  const sku = String(formData.get('sku') ?? '').trim();
  const files = formData.getAll('images').filter(
    (value): value is File => value instanceof File && value.size > 0,
  );
  const price = Number(priceRaw);
  const stock = Number(stockRaw);

  if (!name || name.length > 160 || description.length < 20 || description.length > 5000) {
    fail('Enter a product name and a description between 20 and 5,000 characters.');
  }
  if (!CATEGORIES.some((item) => item.code === brand)) fail('Choose a valid product category.');
  const validSubcategories = PRODUCT_SUBCATEGORIES[brand as keyof typeof PRODUCT_SUBCATEGORIES] ?? [];
  if (!validSubcategories.some((value) => value === category)) {
    fail('Choose a subcategory that belongs to the selected main category.');
  }
  if (!priceRaw || !Number.isFinite(price) || price <= 0) fail('Enter a valid price greater than zero.');
  if (!stockRaw || !Number.isSafeInteger(stock) || stock < 0) fail('Stock must be a whole number equal to or greater than zero.');
  if (!['ETB', 'USD'].includes(currency)) fail('Choose ETB or USD as the product currency.');
  if (files.length < 1 || files.length > 8) fail('Add between one and eight product photos.');
  if (files.some((file) => file.size > MAX_IMAGE_BYTES || !IMAGE_TYPES.has(file.type))) {
    fail('Product photos must be JPG, PNG, WebP or AVIF and no larger than 3 MB each.');
  }

  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=%2Fseller%2Fdashboard%2Fproducts%2Fcreate');
  const [{ data: profile }, { data: shop }] = await Promise.all([
    supabase.from('profiles').select('role').eq('id', user.id).maybeSingle(),
    supabase.from('seller_profiles').select('approval_status').eq('id', user.id).maybeSingle(),
  ]);
  if (profile?.role !== 'seller' || !shop) redirect('/seller');
  if (shop.approval_status !== 'approved') {
    fail('Your seller account must be approved before you can submit product listings.');
  }

  let imageUrls: string[];
  try {
    imageUrls = await Promise.all(files.map(uploadProductImage));
  } catch (error) {
    fail(error instanceof Error ? error.message : 'Product photo upload failed.');
  }

  const slug = makeSlug(name);
  const { data: product, error } = await supabase.from('products').insert({
    name,
    description,
    price,
    currency,
    brand,
    category,
    manufacturer: manufacturer || null,
    count_in_stock: stock,
    images: imageUrls,
    thumbnail_url: imageUrls[0],
    status: 'pending',
    seller_id: user.id,
    slug,
    sku: sku || null,
    is_new_arrival: true,
    is_bestseller: false,
    is_on_sale: false,
    rating: 0,
    num_reviews: 0,
  }).select('id').single();

  if (error || !product) fail('Your product could not be submitted. Check the details and try again.');
  revalidatePath('/seller/dashboard');
  revalidatePath('/seller/dashboard/products');
  revalidatePath('/sellers');
  redirect('/seller/dashboard/products?created=1');
}
