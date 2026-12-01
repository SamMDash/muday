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
      <main id="main" className="container-page py-10 lg:py-14">
        <div className="mx-auto max-w-2xl">
          <Markdown source={source} />
        </div>
      </main>
      <SiteFooter />
    </>
  );
}
