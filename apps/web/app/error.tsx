'use client';

import Link from 'next/link';
import { useEffect } from 'react';

export default function Error({
  error,
  reset,
}: {
  error: Error & { digest?: string };
  reset: () => void;
}) {
  useEffect(() => {
    console.error('Storefront error:', error.message);
  }, [error]);

  return (
    <main id="main" tabIndex={-1} className="container-page grid min-h-[60vh] place-items-center py-16 text-center">
      <div className="max-w-md">
        <h1 className="font-display text-[32px] tracking-tight text-heading">
          Something went wrong on our side
        </h1>
        <p className="mt-3 text-sm leading-relaxed text-muted">
          The page failed to load. Your bag and account are safe — try again, and if
          it keeps happening, contact support.
        </p>
        <div className="mt-7 flex flex-wrap justify-center gap-3">
          <button
            type="button"
            onClick={reset}
            className="h-11 rounded-full bg-accent px-6 text-sm font-semibold text-on-accent hover:bg-accent-hover"
          >
            Try again
          </button>
          <Link
            href="/"
            className="h-11 rounded-full border border-line px-6 text-sm font-semibold leading-[44px] text-ink hover:border-ink"
          >
            Back home
          </Link>
        </div>
      </div>
    </main>
  );
}
