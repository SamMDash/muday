import { redirect } from 'next/navigation';

/** Product sales analytics are unavailable because MUDAY does not manage orders or payments. */
export default function SellerAnalyticsPage(): never {
  redirect('/seller/dashboard');
}
