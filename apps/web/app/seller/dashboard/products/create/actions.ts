'use server';

import { randomUUID } from 'node:crypto';
import { revalidatePath } from 'next/cache';
import { redirect } from 'next/navigation';
import { CATEGORIES, PRODUCT_SUBCATEGORIES } from '@/lib/catalogue';
import { createClient } from '@/lib/supabase/server';

const fail = (message: string): never =>
  redirect('/seller/dashboard/products/create?error=' + encodeURIComponent(message));

function isCloudinaryImageUrl(value: string) {
  try {
    const url = new URL(value);
    const cloudName = process.env.NEXT_PUBLIC_CLOUDINARY_CLOUD_NAME ?? process.env.CLOUDINARY_CLOUD_NAME ?? 'djqujq4oj';
    return url.protocol === 'https:' &&
      url.hostname === 'res.cloudinary.com' &&
      url.pathname.startsWith(`/${cloudName}/image/upload/`);
  } catch {
    return false;
  }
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
  const specificationsRaw = String(formData.get('specifications') ?? '').trim();
  const specifications = specificationsRaw.split(/\r?\n/).map((line) => line.trim()).filter(Boolean);
  const mainCategory = String(formData.get('mainCategory') ?? '').trim();
  const subcategory = String(formData.get('subcategory') ?? '').trim().toUpperCase();
  const productBrand = String(formData.get('productBrand') ?? '').trim();
  const priceRaw = String(formData.get('price') ?? '').trim();
  const stockRaw = String(formData.get('stock') ?? '').trim();
  const availabilityStatus = String(formData.get('availabilityStatus') ?? 'available').trim();
  const currency = String(formData.get('currency') ?? 'ETB').trim().toUpperCase();
  const pricingStrategy = String(formData.get('pricingStrategy') ?? 'fixed').trim();
  const sku = String(formData.get('sku') ?? '').trim();
  const imageUrls = formData.getAll('imageUrls').map(String).filter(Boolean);
  const price = Number(priceRaw);
  const stock = stockRaw === '' ? null : Number(stockRaw);

  if (name.length < 3 || name.length > 160 || description.length < 20 || description.length > 2000) {
    fail('Enter a product name (3–160 characters) and a description between 20 and 2,000 characters.');
  }
  if (!CATEGORIES.some((item) => item.code === mainCategory)) fail('Choose a valid product category.');
  const validSubcategories = PRODUCT_SUBCATEGORIES[mainCategory as keyof typeof PRODUCT_SUBCATEGORIES] ?? [];
  if (!validSubcategories.some((value) => value === subcategory)) {
    fail('Choose a subcategory that belongs to the selected main category.');
  }
  if (!priceRaw || !Number.isFinite(price) || price <= 0 || price > 999999999.99 || !/^\d+(?:\.\d{1,2})?$/.test(priceRaw)) fail('Enter a valid price with up to two decimal places.');
  if (!['available', 'limited', 'out_of_stock', 'sold'].includes(availabilityStatus)) fail('Choose a valid availability status.');
  if (availabilityStatus === 'limited' && (!stockRaw || !Number.isSafeInteger(stock) || Number(stock) <= 0)) fail('Enter a positive whole-number quantity for a limited-quantity listing.');
  if (availabilityStatus === 'available' && stockRaw && (!Number.isSafeInteger(stock) || Number(stock) <= 0)) fail('For Available, leave quantity blank or enter a positive whole number.');
  if ((availabilityStatus === 'out_of_stock' || availabilityStatus === 'sold') && stockRaw) fail('Do not enter a quantity for an out-of-stock or sold listing.');
  if (!['ETB', 'USD', 'EUR'].includes(currency)) fail('Choose ETB, USD or EUR as the product currency.');
  if (!['fixed', 'negotiable'].includes(pricingStrategy)) fail('Choose a valid price arrangement.');
  if (specificationsRaw.length > 1500 || specifications.length > 30) fail('Keep specifications within 1,500 characters and 30 lines.');
  if (productBrand.length > 120 || sku.length > 80) fail('Product brand must be 120 characters or fewer; SKU must be 80 characters or fewer.');
  if (imageUrls.length < 1 || imageUrls.length > 8 || imageUrls.some((url) => !isCloudinaryImageUrl(url))) {
    fail('Add between one and eight product photos using the MUDAY image uploader.');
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

  const slug = makeSlug(name);
  const { data: product, error } = await supabase.from('products').insert({
    name,
    description,
    specifications,
    price,
    currency,
    pricing_strategy: pricingStrategy,
    brand: mainCategory,
    category: subcategory,
    main_category: mainCategory,
    subcategory,
    product_brand: productBrand || null,
    availability_status: availabilityStatus,
    count_in_stock: availabilityStatus === 'out_of_stock' || availabilityStatus === 'sold' ? 0 : stock,
    images: imageUrls,
    thumbnail_url: imageUrls[0],
    status: 'pending',
    seller_id: user.id,
    slug,
    sku: sku || null,
    is_new_arrival: false,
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
