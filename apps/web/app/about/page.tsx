import type { Metadata } from 'next';
import { promises as fs } from 'node:fs';
import path from 'node:path';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { Markdown } from '@/components/markdown';
import { getViewer } from '@/lib/auth';

export const metadata: Metadata = {
  title: 'About MUDAY',
  description:
    'MUDAY is a cultural marketplace connecting Ethiopian makers, weavers and designers with buyers who value authenticity.',
};

export default async function AboutPage() {
  const user = await getViewer();
  const source = await fs.readFile(path.join(process.cwd(), 'content/about.md'), 'utf8');

  return (
    <>
      <SiteHeader userEmail={user?.email ?? null} />
      <main id="main" className="container-page py-10 lg:py-14">
        <div className="mx-auto max-w-2xl">
          <p className="text-[12px] font-semibold uppercase tracking-[0.18em] text-accent">
            About
          </p>
          <div className="mt-4">
            <Markdown source={source} />
          </div>
        </div>
      </main>
      <SiteFooter />
    </>
  );
}
