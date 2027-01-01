import { redirect } from 'next/navigation';

/** Product orders are not managed by MUDAY. */
export default function OrdersPage(): never {
  redirect('/cart');
}
