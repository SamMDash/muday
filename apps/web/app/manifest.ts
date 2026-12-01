import type { MetadataRoute } from 'next';

export default function manifest(): MetadataRoute.Manifest {
  return {
    name: 'MUDAY — Ethiopian Marketplace',
    short_name: 'MUDAY',
    description:
      'Habesha dresses, chiffon, leather and home pieces from verified Ethiopian makers.',
    start_url: '/',
    display: 'standalone',
    background_color: '#FAF9F6',
    theme_color: '#0F7B4D',
    icons: [
      { src: '/icon.png', sizes: '512x512', type: 'image/png' },
      { src: '/icon.png', sizes: '192x192', type: 'image/png' },
    ],
  };
}
