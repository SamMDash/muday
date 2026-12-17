'use client';

import { useEffect } from 'react';
import { usePathname } from 'next/navigation';

export function SkipToContent() {
  const pathname = usePathname();

  useEffect(() => {
    if (pathname === '/checkout') return;
    try {
      for (let index = window.sessionStorage.length - 1; index >= 0; index--) {
        const key = window.sessionStorage.key(index);
        if (key?.startsWith('muday:checkout-attempt:')) {
          window.sessionStorage.removeItem(key);
        }
      }
    } catch {
      // Storage may be unavailable in hardened or private browsing contexts.
    }
  }, [pathname]);

  return (
    <a
      href="#main"
      className="skip-to-content"
      onClick={(event) => {
        const target = document.getElementById('main');
        if (!target) return;
        event.preventDefault();
        target.setAttribute('tabindex', '-1');
        target.focus();
        target.scrollIntoView({ block: 'start' });
      }}
    >
      Skip to main content
    </a>
  );
}
