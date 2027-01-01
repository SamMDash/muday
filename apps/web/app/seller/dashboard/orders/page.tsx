import { redirect } from 'next/navigation';

/** Sellers arrange exchange directly with buyers; MUDAY has no order fulfilment workflow. */
export default function SellerOrdersPage(): never {
  redirect('/seller/dashboard');
}
