import { redirect } from 'next/navigation';

/** Product checkout is intentionally disabled: the cart is a buyer shortlist. */
export default function CheckoutPage(): never {
  redirect('/cart');
}
