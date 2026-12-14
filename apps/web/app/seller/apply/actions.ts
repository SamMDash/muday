'use server';

import { headers } from 'next/headers';
import { redirect } from 'next/navigation';
import { CATEGORIES } from '@/lib/catalogue';
import { createClient } from '@/lib/supabase/server';

const fail = (message: string): never =>
  redirect('/seller/apply?error=' + encodeURIComponent(message));

export async function applyAsSeller(formData: FormData) {
  const name = String(formData.get('name') ?? '').trim();
  const email = String(formData.get('email') ?? '').trim().toLowerCase();
  const password = String(formData.get('password') ?? '');
  const shopName = String(formData.get('shopName') ?? '').trim();
  const businessCategory = String(formData.get('businessCategory') ?? '').trim();
  const businessDescription = String(formData.get('businessDescription') ?? '').trim();
  const phone = String(formData.get('phone') ?? '').trim();
  const street = String(formData.get('street') ?? '').trim();
  const city = String(formData.get('city') ?? '').trim();
  const region = String(formData.get('region') ?? '').trim();
  const establishedYearRaw = String(formData.get('establishedYear') ?? '').trim();
  const website = String(formData.get('website') ?? '').trim();
  const instagram = String(formData.get('instagram') ?? '').trim();
  const facebook = String(formData.get('facebook') ?? '').trim();
  const telegram = String(formData.get('telegram') ?? '').trim();
  const specialties = String(formData.get('specialties') ?? '')
    .split(',')
    .map((value) => value.trim())
    .filter(Boolean)
    .slice(0, 8);
  const establishedYear = establishedYearRaw ? Number(establishedYearRaw) : null;

  if (!name || !email || !password || !shopName || !businessCategory || !businessDescription || !phone || !city || !region) {
    fail('Complete all required fields before submitting your application.');
  }
  if (password.length < 8) fail('Use a password with at least 8 characters.');
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) fail('Enter a valid email address.');
  if (!CATEGORIES.some((category) => category.code === businessCategory)) {
    fail('Choose a valid shop category.');
  }
  if (businessDescription.length < 30) {
    fail('Please describe your shop in at least 30 characters.');
  }
  const currentYear = new Date().getFullYear();
  if (establishedYear !== null && (!Number.isInteger(establishedYear) || establishedYear < 1900 || establishedYear > currentYear)) {
    fail('Enter a valid year your business was established.');
  }

  const origin = (await headers()).get('origin') ?? process.env.NEXT_PUBLIC_SITE_URL ?? 'https://mudayshop.com';
  const supabase = await createClient();
  const { data, error } = await supabase.auth.signUp({
    email,
    password,
    options: {
      data: {
        name,
        phoneNumber: phone,
        role: 'seller',
        seller_profile: {
          shopName,
          businessName: shopName,
          businessCategory,
          businessType: 'Retail',
          businessDescription,
          businessAddress: { street, city, region, phone },
          establishedYear,
          specialties,
          businessImages: [],
          registrationType: 'self-registered',
          approvalStatus: 'pending',
          isVerified: false,
          website,
          socialMedia: { instagram, facebook, telegram },
        },
      },
      emailRedirectTo: `${origin}/auth/callback?next=/seller/application-submitted`,
    },
  });

  if (error) fail(error.message);
  if (!data.user) fail('We could not create your account. Please try again.');
  redirect('/seller/application-submitted?email=' + encodeURIComponent(email));
}
