import type { Metadata } from 'next';
import { promises as fs } from 'node:fs';
import path from 'node:path';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { Markdown } from '@/components/markdown';
import { getViewer } from '@/lib/auth';

export const metadata: Metadata = {
  title: 'Privacy policy',
  description: 'How MUDAY collects, uses and protects your personal information.',
};

export default async function PrivacyPage() {
  const user = await getViewer();
  const source = await fs.readFile(path.join(process.cwd(), 'content/privacy_policy.md'), 'utf8');

  return (
    <>
      <SiteHeader userEmail={user?.email ?? null} />
      <main id="main" className="container-page py-12 lg:py-16">
        <header className="mx-auto mb-8 max-w-3xl">
          <p className="text-[10px] font-semibold uppercase tracking-[0.2em] text-accent">MUDAY · Legal</p>
          <h1 className="mt-3 font-display text-[34px] tracking-tight text-heading sm:text-[42px]">Privacy and data</h1>
          <p className="mt-3 text-sm leading-6 text-muted">Review how account and personal information is handled.</p>
        </header>
        <section className="mx-auto max-w-3xl rounded-[var(--radius)] border border-line bg-surface px-6 py-7 shadow-[0_8px_28px_rgba(48,35,24,0.035)] sm:px-9 sm:py-10">
          <Markdown source={source} />
        </section>
      </main>
      <SiteFooter />
    </>
  );
}
