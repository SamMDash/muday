import type { NextConfig } from 'next';

const nextConfig: NextConfig = {
  allowedDevOrigins: ['*.vercel.run', 'preview-check.vercel.run'],
  experimental: {
    // Seller onboarding and product forms upload several images per submission.
    serverActions: { bodySizeLimit: '32mb' },
  },
  images: {
    remotePatterns: [
      { protocol: 'https', hostname: 'res.cloudinary.com' },
      { protocol: 'https', hostname: '*.supabase.co' },
      { protocol: 'https', hostname: 'images.unsplash.com' },
    ],
  },
};

export default nextConfig;
