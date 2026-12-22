import type { MetadataRoute } from 'next';
import { CATEGORIES } from '@/lib/catalogue';

export default function sitemap(): MetadataRoute.Sitemap {
  const base = (process.env.NEXT_PUBLIC_SITE_URL ?? 'https://app.mudayshop.com').replace(/\/$/, '');
  const now = new Date();

  const staticRoutes = [
    '',
    '/products',
    '/sellers',
    '/about',
    '/help',
    '/size-guide',
    '/privacy',
    '/terms',
  ].map((path) => ({
    url: `${base}${path}`,
    lastModified: now,
    changeFrequency: 'weekly' as const,
    priority: path === '' ? 1 : 0.7,
  }));

  const categories = CATEGORIES.map((category) => ({
    url: `${base}/products/${category.slug}`,
    lastModified: now,
    changeFrequency: 'weekly' as const,
    priority: 0.8,
  }));

  return [...staticRoutes, ...categories];
}
