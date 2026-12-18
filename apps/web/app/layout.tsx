import type { Metadata } from 'next';
import { Fraunces, Inter } from 'next/font/google';
import { CartProvider } from '@/components/cart-provider';
import { WishlistProvider } from '@/components/wishlist-provider';
import { SkipToContent } from '@/components/skip-to-content';
import './globals.css';

const inter = Inter({
  subsets: ['latin'],
  variable: '--font-inter',
  display: 'swap',
});

const fraunces = Fraunces({
  subsets: ['latin'],
  variable: '--font-fraunces',
  display: 'swap',
  axes: ['SOFT', 'WONK'],
});

export const metadata: Metadata = {
  metadataBase: new URL(
    (process.env.NEXT_PUBLIC_SITE_URL ?? 'https://muday-mudayshop.vercel.app').replace(/\/+$/, ''),
  ),
  title: {
    default: 'MUDAY — Authentic Ethiopian marketplace',
    template: '%s · MUDAY',
  },
  description:
    'Hand-picked habesha dresses, chiffon, leather and jewellery from verified Ethiopian makers. Honest stock, fair prices, fast delivery.',
  openGraph: {
    type: 'website',
    siteName: 'MUDAY',
    locale: 'en_ET',
  },
  robots: { index: true, follow: true },
};

export default function RootLayout({
  children,
}: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="en" className={`${inter.variable} ${fraunces.variable}`}>
      <body className="min-h-dvh antialiased">
        <SkipToContent />
        <WishlistProvider>
          <CartProvider>{children}</CartProvider>
        </WishlistProvider>
      </body>
    </html>
  );
}
