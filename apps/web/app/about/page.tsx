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
      <main id="main" className="container-page py-12 lg:py-16">
        <header className="mx-auto max-w-3xl">
          <p className="text-[10px] font-semibold uppercase tracking-[0.2em] text-accent">MUDAY · Our story</p>
          <h1 className="mt-3 font-display text-[36px] leading-tight tracking-tight text-heading sm:text-[46px]">A marketplace rooted in culture</h1>
          <p className="mt-4 max-w-2xl text-sm leading-7 text-muted">Discover the purpose and perspective behind MUDAY.</p>
        </header>
        <section className="mx-auto mt-9 max-w-3xl rounded-[var(--radius)] border border-line bg-surface px-6 py-7 shadow-[0_8px_28px_rgba(48,35,24,0.035)] sm:px-10 sm:py-10">
          <div className="prose-muday">
            <Markdown source={source} />
          </div>
        </section>
      </main>
      <SiteFooter />
    </>
  );
}
