import { redirect } from 'next/navigation';

/** Personal delivery addresses are not part of MUDAY's independent-exchange model. */
export default function AddressesPage(): never {
  redirect('/account');
}
