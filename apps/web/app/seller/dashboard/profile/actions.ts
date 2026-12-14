'use server';

import { revalidatePath } from 'next/cache';
import { redirect } from 'next/navigation';
import { CATEGORIES } from '@/lib/catalogue';
import { createClient } from '@/lib/supabase/server';

const fail = (message: string): never =>
  redirect('/seller/dashboard/profile?error=' + encodeURIComponent(message));

const MAX_IMAGE_BYTES = 5 * 1024 * 1024;
const IMAGE_TYPES = new Set(['image/jpeg', 'image/png', 'image/webp', 'image/avif']);

async function uploadSellerImage(file: File, folder: string): Promise<string> {
  if (!file.size || file.size > MAX_IMAGE_BYTES || !IMAGE_TYPES.has(file.type)) {
    throw new Error('Images must be JPG, PNG, WebP or AVIF and no larger than 5 MB each.');
  }
  const cloudName = process.env.CLOUDINARY_CLOUD_NAME ?? 'djqujq4oj';
  const uploadPreset = process.env.CLOUDINARY_AVATAR_PRESET ?? 'zemen_avatars';
  const payload = new FormData();
  payload.set('file', file);
  payload.set('upload_preset', uploadPreset);
  payload.set('folder', `muday/sellers/${folder}`);
  const response = await fetch(`https://api.cloudinary.com/v1_1/${cloudName}/image/upload`, {
    method: 'POST',
    body: payload,
    cache: 'no-store',
  });
  const result = await response.json() as { secure_url?: string; error?: { message?: string } };
  if (!response.ok || !result.secure_url) {
    throw new Error(result.error?.message || 'A shop image could not be uploaded.');
  }
  return result.secure_url;
}

export async function updateSellerProfile(formData: FormData) {
  const shopName = String(formData.get('shopName') ?? '').trim();
  const businessCategory = String(formData.get('businessCategory') ?? '').trim();
  const businessDescription = String(formData.get('businessDescription') ?? '').trim();
  const phone = String(formData.get('phone') ?? '').trim();
  const street = String(formData.get('street') ?? '').trim();
  const city = String(formData.get('city') ?? '').trim();
  const region = String(formData.get('region') ?? '').trim();
  const website = String(formData.get('website') ?? '').trim();
  const instagram = String(formData.get('instagram') ?? '').trim();
  const facebook = String(formData.get('facebook') ?? '').trim();
  const telegram = String(formData.get('telegram') ?? '').trim();
  const establishedRaw = String(formData.get('establishedYear') ?? '').trim();
  const establishedYear = establishedRaw ? Number(establishedRaw) : null;
  const specialties = String(formData.get('specialties') ?? '')
    .split(',').map((value) => value.trim()).filter(Boolean).slice(0, 8);
  const logoFile = formData.get('logoImage');
  const galleryFiles = formData.getAll('businessImages').filter(
    (value): value is File => value instanceof File && value.size > 0,
  );
  const removeImages = new Set(formData.getAll('removeBusinessImages').map(String));

  if (!shopName || shopName.length > 80 || !businessCategory || !businessDescription || businessDescription.length < 30 || !phone || !city || !region) {
    fail('Complete all required shop details. The description must contain at least 30 characters.');
  }
  if (!CATEGORIES.some((category) => category.code === businessCategory)) {
    fail('Choose a valid shop category.');
  }
  if (establishedYear !== null && (!Number.isInteger(establishedYear) || establishedYear < 1900 || establishedYear > new Date().getFullYear())) {
    fail('Enter a valid establishment year.');
  }
  if (website && !/^https?:\\/\\//i.test(website)) fail('Enter a website URL beginning with http:// or https://.');
  if (galleryFiles.length > 5) fail('Upload no more than five new shop photos at a time.');

  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=%2Fseller%2Fdashboard%2Fprofile');

  const [{ data: profile }, { data: shop, error: shopError }] = await Promise.all([
    supabase.from('profiles').select('role').eq('id', user.id).maybeSingle(),
    supabase.from('seller_profiles').select('id, business_images, logo_url').eq('id', user.id).maybeSingle(),
  ]);
  if (profile?.role !== 'seller' || !shop || shopError) redirect('/seller');

  const currentImages = Array.isArray(shop.business_images)
    ? shop.business_images.filter((value): value is string => typeof value === 'string')
    : [];
  const keptImages = currentImages.filter((url) => !removeImages.has(url));
  if (keptImages.length + galleryFiles.length > 6) {
    fail('A shop can display up to six gallery photos. Remove an existing photo before adding more.');
  }

  let logoUrl = shop.logo_url ?? null;
  let newImages: string[] = [];
  try {
    if (logoFile instanceof File && logoFile.size > 0) {
      logoUrl = await uploadSellerImage(logoFile, 'logos');
    }
    newImages = await Promise.all(galleryFiles.map((file) => uploadSellerImage(file, 'gallery')));
  } catch (error) {
    fail(error instanceof Error ? error.message : 'Shop image upload failed.');
  }

  const { error } = await supabase.from('seller_profiles').update({
    shop_name: shopName,
    business_name: shopName,
    business_category: businessCategory,
    business_description: businessDescription,
    business_address: { street, city, region, phone },
    established_year: establishedYear,
    specialties,
    business_images: [...keptImages, ...newImages],
    logo_url: logoUrl,
    website: website || null,
    social_media: { instagram, facebook, telegram },
  }).eq('id', user.id);

  if (error) fail('Your shop profile could not be saved. Please try again.');
  revalidatePath('/seller/dashboard');
  revalidatePath('/seller/dashboard/profile');
  revalidatePath('/sellers');
  revalidatePath(`/sellers/${user.id}`);
  redirect('/seller/dashboard/profile?updated=1');
}
