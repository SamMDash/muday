import { redirect } from 'next/navigation';

/** Legacy order URLs no longer represent a MUDAY marketplace workflow. */
export default function OrderDetailPage(): never {
  redirect('/cart');
}
