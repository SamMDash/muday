'use server';

import { revalidatePath } from 'next/cache';
import { redirect } from 'next/navigation';
import { CATEGORIES, PRODUCT_SUBCATEGORIES } from '@/lib/catalogue';
import { createClient } from '@/lib/supabase/server';

const fail = (message: string): never =>
  redirect('/seller/dashboard/products?error=' + encodeURIComponent(message));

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

export async function updateSellerProduct(formData: FormData) {
  const productId = String(formData.get('productId') ?? '').trim();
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
  const price = Number(priceRaw);
  const stock = stockRaw === '' ? null : Number(stockRaw);
  const newImages = formData.getAll('imageUrls').map(String).filter(Boolean);
  const removeImages = new Set(formData.getAll('removeImages').map(String));

  if (!productId || name.length < 3 || name.length > 160) return fail('Enter a product name between 3 and 160 characters.');
  if (description.length < 20 || description.length > 2000) return fail('The product description must be between 20 and 2,000 characters.');
  if (!CATEGORIES.some((item) => item.code === mainCategory)) return fail('Choose a valid product category.');
  const validSubcategories = PRODUCT_SUBCATEGORIES[mainCategory as keyof typeof PRODUCT_SUBCATEGORIES] ?? [];
  if (!validSubcategories.some((value) => value === subcategory)) {
    return fail('Choose a subcategory that belongs to the selected main category.');
  }
  if (!priceRaw || !Number.isFinite(price) || price <= 0 || price > 999999999.99 || !/^\d+(?:\.\d{1,2})?$/.test(priceRaw)) return fail('Enter a valid price with up to two decimal places.');
  if (!['available', 'limited', 'out_of_stock', 'sold'].includes(availabilityStatus)) return fail('Choose a valid availability status.');
  if (availabilityStatus === 'limited' && (!stockRaw || !Number.isSafeInteger(stock) || Number(stock) <= 0)) return fail('Enter a positive whole-number quantity for a limited-quantity listing.');
  if (availabilityStatus === 'available' && stockRaw && (!Number.isSafeInteger(stock) || Number(stock) <= 0)) return fail('For Available, leave quantity blank or enter a positive whole number.');
  if ((availabilityStatus === 'out_of_stock' || availabilityStatus === 'sold') && stockRaw) return fail('Do not enter a quantity for an out-of-stock or sold listing.');
  if (!['ETB', 'USD', 'EUR'].includes(currency)) return fail('Choose ETB, USD or EUR as the product currency.');
  if (!['fixed', 'negotiable'].includes(pricingStrategy)) return fail('Choose a valid price arrangement.');
  if (specificationsRaw.length > 1500 || specifications.length > 30) return fail('Keep specifications within 1,500 characters and 30 lines.');
  if (productBrand.length > 120) return fail('Product brand must be 120 characters or fewer.');
  if (newImages.length > 8 || newImages.some((url) => !isCloudinaryImageUrl(url))) {
    return fail('Add up to eight new product photos using the MUDAY image uploader.');
  }

  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=%2Fseller%2Fdashboard%2Fproducts');

  const { data: ownedProduct, error: lookupError } = await supabase
    .from('products')
    .select('id, images, status, listing_state')
    .eq('id', productId)
    .eq('seller_id', user.id)
    .maybeSingle();

  if (lookupError || !ownedProduct) {
    return fail('That product could not be found in your seller account.');
  }

  const currentImages = Array.isArray(ownedProduct.images)
    ? ownedProduct.images.filter((value): value is string => typeof value === 'string')
    : [];
  const keptImages = currentImages.filter((url) => !removeImages.has(url));
  if (keptImages.length + newImages.length < 1 || keptImages.length + newImages.length > 8) {
    return fail('A product must have between one and eight photos. Remove or add photos to meet this limit.');
  }
  const images = [...keptImages, ...newImages];

  const { error } = await supabase
    .from('products')
    .update({
      name,
      description,
      specifications,
      brand: mainCategory,
      category: subcategory,
      main_category: mainCategory,
      subcategory,
      product_brand: productBrand || null,
      price,
      currency,
      pricing_strategy: pricingStrategy,
      availability_status: availabilityStatus,
      count_in_stock: availabilityStatus === 'out_of_stock' || availabilityStatus === 'sold' ? 0 : stock,
      images,
      thumbnail_url: images[0],
      ...(ownedProduct.status === 'approved' || ownedProduct.status === 'rejected'
        ? { status: 'pending' }
        : {}),
    })
    .eq('id', productId)
    .eq('seller_id', user.id);

  if (error) return fail('The product could not be updated. Please check the details and try again.');

  revalidatePath('/seller/dashboard');
  revalidatePath('/seller/dashboard/products');
  revalidatePath('/products');
  revalidatePath(`/product/${productId}`);
  redirect('/seller/dashboard/products?updated=1');
}

/**
 * Pause or reactivate an approved seller listing without changing its
 * moderation status, product details, or inventory.
 */
export async function setSellerProductListingState(formData: FormData) {
  const productId = String(formData.get('productId') ?? '').trim();
  const listingState = String(formData.get('listingState') ?? '').trim();
  if (!productId || !['active', 'paused'].includes(listingState)) {
    return fail('Choose a valid listing visibility action.');
  }

  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=%2Fseller%2Fdashboard%2Fproducts');

  const { data: ownedProduct, error: lookupError } = await supabase
    .from('products')
    .select('id, status')
    .eq('id', productId)
    .eq('seller_id', user.id)
    .maybeSingle();

  if (lookupError || !ownedProduct) {
    return fail('That product could not be found in your seller account.');
  }
  if (ownedProduct.status !== 'approved') {
    return fail('Only approved listings can be paused or reactivated.');
  }

  const { error } = await supabase
    .from('products')
    .update({ listing_state: listingState, updated_at: new Date().toISOString() })
    .eq('id', productId)
    .eq('seller_id', user.id);

  if (error) return fail('Listing visibility could not be updated. Please try again.');

  revalidatePath('/seller/dashboard');
  revalidatePath('/seller/dashboard/products');
  revalidatePath('/products');
  revalidatePath(`/product/${productId}`);
  redirect('/seller/dashboard/products?updated=1');
}

/** Delete a seller-owned listing, including paused and moderated listings. */
export async function deleteSellerProduct(formData: FormData) {
  const productId = String(formData.get('productId') ?? '').trim();
  if (!productId) return fail('A product ID is required.');

  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=%2Fseller%2Fdashboard%2Fproducts');

  const { data: deleted, error } = await supabase
    .from('products')
    .delete()
    .eq('id', productId)
    .eq('seller_id', user.id)
    .select('id')
    .maybeSingle();

  if (error || !deleted) {
    return fail('The listing could not be deleted. It may no longer exist or you may not have permission.');
  }

  revalidatePath('/seller/dashboard');
  revalidatePath('/seller/dashboard/products');
  revalidatePath('/products');
  revalidatePath('/product/' + productId);
  revalidatePath('/sellers');
  revalidatePath('/sellers/' + user.id);
  redirect('/seller/dashboard/products?deleted=1');
}
