'use server';

import { revalidatePath } from 'next/cache';
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';

async function requireUser() {
  const supabase = await createClient();
  const {
    data: { user },
  } = await supabase.auth.getUser();
  if (!user) redirect('/login?next=/account/addresses');
  return { supabase, user };
}

export async function saveAddress(formData: FormData) {
  const { supabase, user } = await requireUser();
  const id = String(formData.get('id') ?? '');
  const record = {
    user_id: user.id,
    full_name: String(formData.get('fullName') ?? '').trim(),
    phone_number: String(formData.get('phone') ?? '').trim(),
    address_line1: String(formData.get('address') ?? '').trim(),
    address_line2: String(formData.get('address2') ?? '').trim() || null,
    city: String(formData.get('city') ?? '').trim(),
    state: String(formData.get('city') ?? '').trim(),
    postal_code: String(formData.get('postalCode') ?? '0000').trim() || '0000',
    country: 'Ethiopia',
    is_default: formData.get('isDefault') === 'on',
  };

  if (!record.full_name || !record.phone_number || !record.address_line1 || !record.city) {
    redirect('/account/addresses?error=' + encodeURIComponent('Fill in name, phone, address and city.'));
  }

  if (record.is_default) {
    await supabase
      .from('addresses')
      .update({ is_default: false })
      .eq('user_id', user.id);
  }

  const { error } = id
    ? await supabase.from('addresses').update(record).eq('id', id).eq('user_id', user.id)
    : await supabase.from('addresses').insert(record);

  if (error) {
    redirect('/account/addresses?error=' + encodeURIComponent(error.message));
  }

  revalidatePath('/account/addresses');
  revalidatePath('/checkout');
  redirect('/account/addresses?saved=1');
}

export async function makeDefault(formData: FormData) {
  const { supabase, user } = await requireUser();
  const id = String(formData.get('id') ?? '');
  if (!id) redirect('/account/addresses');

  await supabase.from('addresses').update({ is_default: false }).eq('user_id', user.id);
  await supabase.from('addresses').update({ is_default: true }).eq('id', id).eq('user_id', user.id);

  revalidatePath('/account/addresses');
  redirect('/account/addresses?saved=1');
}

export async function deleteAddress(formData: FormData) {
  const { supabase, user } = await requireUser();
  const id = String(formData.get('id') ?? '');
  if (!id) redirect('/account/addresses');

  await supabase.from('addresses').delete().eq('id', id).eq('user_id', user.id);

  revalidatePath('/account/addresses');
  redirect('/account/addresses?deleted=1');
}
