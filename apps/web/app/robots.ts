import type { MetadataRoute } from 'next';

const base = (process.env.NEXT_PUBLIC_SITE_URL ?? 'https://app.mudayshop.com').replace(/\/$/, '');

export default function robots(): MetadataRoute.Robots {
  return {
    rules: [
      {
        userAgent: '*',
        allow: '/',
        disallow: ['/account', '/checkout', '/orders', '/cart', '/login', '/reset-password', '/api/'],
      },
    ],
    sitemap: `${base}/sitemap.xml`,
  };
}
