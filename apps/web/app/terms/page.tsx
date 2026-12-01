import type { Metadata } from 'next';
import { promises as fs } from 'node:fs';
import path from 'node:path';
import { SiteHeader } from '@/components/site-header';
import { SiteFooter } from '@/components/site-footer';
import { Markdown } from '@/components/markdown';
import { getViewer } from '@/lib/auth';

export const metadata: Metadata = {
  title: 'Terms of service',
  description: 'The terms that govern buying and selling on MUDAY.',
};

export default async function TermsPage() {
  const user = await getViewer();
  const source = await fs.readFile(
    path.join(process.cwd(), 'content/terms_of_service.md'),
    'utf8',
  );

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
