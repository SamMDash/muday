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

const addressError = (message: string): never =>
  redirect('/account/addresses?error=' + encodeURIComponent(message));

export async function saveAddress(formData: FormData) {
  const { supabase, user } = await requireUser();
  const id = String(formData.get('id') ?? '').trim();
  const record = {
    user_id: user.id,
    full_name: String(formData.get('fullName') ?? '').trim(),
    phone_number: String(formData.get('phone') ?? '').trim(),
    address_line1: String(formData.get('address') ?? '').trim(),
    address_line2: String(formData.get('address2') ?? '').trim() || null,
    city: String(formData.get('city') ?? '').trim(),
    state: String(formData.get('region') ?? '').trim(),
    postal_code: String(formData.get('postalCode') ?? '').trim() || '0000',
    country: 'Ethiopia',
    is_default: formData.get('isDefault') === 'on',
  };

  if (!record.full_name || !record.phone_number || !record.address_line1 || !record.city || !record.state) {
    return addressError('Fill in name, phone, street address, city and region.');
  }
  if (record.full_name.length > 120 || record.phone_number.length > 40 || record.address_line1.length > 250 || (record.address_line2?.length ?? 0) > 250 || record.city.length > 100 || record.state.length > 100 || record.postal_code.length > 20) {
    return addressError('One or more address fields are too long.');
  }

  const result = id
    ? await supabase.from('addresses').update(record).eq('id', id).eq('user_id', user.id).select('id').maybeSingle()
    : await supabase.from('addresses').insert(record).select('id').single();

  const savedAddressId = result.data?.id;
  if (result.error || !savedAddressId) {
    return addressError('The address could not be saved. Check the details and try again.');
  }

  if (record.is_default) {
    const { error } = await supabase.from('addresses')
      .update({ is_default: false })
      .eq('user_id', user.id)
      .neq('id', savedAddressId);
    if (error) return addressError('The address was saved, but the default address could not be updated.');
  }

  revalidatePath('/account/addresses');
  revalidatePath('/checkout');
  redirect('/account/addresses?saved=1');
}

export async function makeDefault(formData: FormData) {
  const { supabase, user } = await requireUser();
  const id = String(formData.get('id') ?? '').trim();
  if (!id) redirect('/account/addresses');

  const { data, error: selectedError } = await supabase.from('addresses')
    .update({ is_default: true })
    .eq('id', id)
    .eq('user_id', user.id)
    .select('id')
    .maybeSingle();
  if (selectedError || !data) return addressError('That saved address could not be found.');

  const { error } = await supabase.from('addresses')
    .update({ is_default: false })
    .eq('user_id', user.id)
    .neq('id', id);
  if (error) return addressError('The default address could not be updated.');

  revalidatePath('/account/addresses');
  revalidatePath('/checkout');
  redirect('/account/addresses?saved=1');
}

export async function deleteAddress(formData: FormData) {
  const { supabase, user } = await requireUser();
  const id = String(formData.get('id') ?? '').trim();
  if (!id) redirect('/account/addresses');

  const { data: target, error: lookupError } = await supabase.from('addresses')
    .select('id, is_default')
    .eq('id', id)
    .eq('user_id', user.id)
    .maybeSingle();
  const targetIsDefault = target?.is_default ?? false;
  if (lookupError || !target) return addressError('That saved address could not be found.');

  const { error } = await supabase.from('addresses')
    .delete()
    .eq('id', id)
    .eq('user_id', user.id);
  if (error) return addressError('The address could not be removed.');

  if (targetIsDefault) {
    const { data: nextAddress } = await supabase.from('addresses')
      .select('id')
      .eq('user_id', user.id)
      .order('created_at', { ascending: true })
      .limit(1)
      .maybeSingle();
    if (nextAddress) {
      await supabase.from('addresses').update({ is_default: true })
        .eq('id', nextAddress.id).eq('user_id', user.id);
    }
  }

  revalidatePath('/account/addresses');
  revalidatePath('/checkout');
  redirect('/account/addresses?deleted=1');
}
