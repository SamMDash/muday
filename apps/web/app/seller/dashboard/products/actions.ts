'use server';

import { revalidatePath } from 'next/cache';
import { redirect } from 'next/navigation';
import { CATEGORIES, PRODUCT_SUBCATEGORIES } from '@/lib/catalogue';
import { createClient } from '@/lib/supabase/server';

const fail = (message: string): never =>
  redirect('/seller/dashboard/products?error=' + encodeURIComponent(message));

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

export async function updateSellerProduct(formData: FormData) {
  const productId = String(formData.get('productId') ?? '').trim();
  const name = String(formData.get('name') ?? '').trim();
  const description = String(formData.get('description') ?? '').trim();
  const brand = String(formData.get('brand') ?? '').trim();
  const category = String(formData.get('category') ?? '').trim().toUpperCase();
  const manufacturer = String(formData.get('manufacturer') ?? '').trim();
  const priceRaw = String(formData.get('price') ?? '').trim();
  const stockRaw = String(formData.get('stock') ?? '').trim();
  const price = Number(priceRaw);
  const stock = Number(stockRaw);
  const newFiles = formData.getAll('images').filter(
    (value): value is File => value instanceof File && value.size > 0,
  );
  const removeImages = new Set(formData.getAll('removeImages').map(String));

  if (!productId || !name || name.length > 200) fail('Enter a product name of up to 200 characters.');
  if (description.length < 20 || description.length > 5000) fail('The product description must be between 20 and 5,000 characters.');
  if (!CATEGORIES.some((item) => item.code === brand)) fail('Choose a valid product category.');
  const validSubcategories = PRODUCT_SUBCATEGORIES[brand as keyof typeof PRODUCT_SUBCATEGORIES] ?? [];
  if (!validSubcategories.some((value) => value === category)) {
    fail('Choose a subcategory that belongs to the selected main category.');
  }
  if (!priceRaw || !Number.isFinite(price) || price <= 0) fail('Enter a valid price greater than zero.');
  if (!stockRaw || !Number.isSafeInteger(stock) || stock < 0) {
    fail('Stock must be a whole number equal to or greater than zero.');
  }
  if (newFiles.length > 8 || newFiles.some((file) => file.size > MAX_IMAGE_BYTES || !IMAGE_TYPES.has(file.type))) {
    fail('Add up to eight JPG, PNG, WebP or AVIF photos, each no larger than 3 MB.');
  }

  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=%2Fseller%2Fdashboard%2Fproducts');

  const { data: ownedProduct, error: lookupError } = await supabase
    .from('products')
    .select('id, images')
    .eq('id', productId)
    .eq('seller_id', user.id)
    .maybeSingle();

  if (lookupError || !ownedProduct) fail('That product could not be found in your seller account.');

  const currentImages = Array.isArray(ownedProduct.images)
    ? ownedProduct.images.filter((value): value is string => typeof value === 'string')
    : [];
  const keptImages = currentImages.filter((url) => !removeImages.has(url));
  if (keptImages.length + newFiles.length < 1 || keptImages.length + newFiles.length > 8) {
    fail('A product must have between one and eight photos. Remove or add photos to meet this limit.');
  }

  let uploadedImages: string[] = [];
  try {
    uploadedImages = await Promise.all(newFiles.map(uploadProductImage));
  } catch (error) {
    fail(error instanceof Error ? error.message : 'Product photo upload failed.');
  }
  const images = [...keptImages, ...uploadedImages];

  const { error } = await supabase
    .from('products')
    .update({
      name,
      description,
      brand,
      category,
      manufacturer: manufacturer || null,
      price,
      count_in_stock: stock,
      images,
      thumbnail_url: images[0],
    })
    .eq('id', productId)
    .eq('seller_id', user.id);

  if (error) fail('The product could not be updated. Please check the details and try again.');

  revalidatePath('/seller/dashboard');
  revalidatePath('/seller/dashboard/products');
  revalidatePath('/products');
  redirect('/seller/dashboard/products?updated=1');
}
