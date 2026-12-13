'use client';

import Image from 'next/image';
import { useCallback, useEffect, useRef, useState } from 'react';

export function ProductGallery({
  images,
  name,
}: {
  images: string[];
  name: string;
}) {
  const [active, setActive] = useState(0);
  const [lightboxOpen, setLightboxOpen] = useState(false);
  const closeButtonRef = useRef<HTMLButtonElement>(null);
  const current = images[active];

  const previous = useCallback(() => {
    setActive((index) => (index - 1 + images.length) % images.length);
  }, [images.length]);

  const next = useCallback(() => {
    setActive((index) => (index + 1) % images.length);
  }, [images.length]);

  useEffect(() => {
    if (!lightboxOpen) return;
    const previousFocus = document.activeElement instanceof HTMLElement ? document.activeElement : null;
    const previousOverflow = document.body.style.overflow;
    closeButtonRef.current?.focus();
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === 'Escape') setLightboxOpen(false);
      if (event.key === 'ArrowLeft') previous();
      if (event.key === 'ArrowRight') next();
      if (event.key === 'Tab') {
        const focusable = document.querySelectorAll<HTMLElement>(
          '.product-lightbox button:not([disabled])',
        );
        const first = focusable[0];
        const last = focusable[focusable.length - 1];
        if (!first || !last) return;
        if (event.shiftKey && document.activeElement === first) {
          event.preventDefault();
          last.focus();
        } else if (!event.shiftKey && document.activeElement === last) {
          event.preventDefault();
          first.focus();
        }
      }
    };
    document.addEventListener('keydown', onKeyDown);
    document.body.style.overflow = 'hidden';
    return () => {
      document.removeEventListener('keydown', onKeyDown);
      document.body.style.overflow = previousOverflow;
      previousFocus?.focus();
    };
  }, [lightboxOpen, next, previous]);

  if (images.length === 0) {
    return (
      <div className="product-gallery__empty grid aspect-[4/5] place-items-center rounded-[var(--radius-lg)] text-sm text-muted-2">
        <span className="text-center">
          <span className="mb-2 block font-display text-2xl tracking-[0.18em] text-accent">MUDAY</span>
          Product photography coming soon
        </span>
      </div>
    );
  }

  return (
    <>
      <div className="product-gallery flex flex-col gap-3 sm:flex-row-reverse sm:items-start sm:gap-4">
        <div className="product-gallery__stage relative aspect-[4/5] flex-1 overflow-hidden rounded-[var(--radius-lg)]">
          <button
            type="button"
            onClick={() => setLightboxOpen(true)}
            className="absolute inset-0 z-[1] block size-full cursor-zoom-in"
            aria-label="Open larger product photo"
          >
            <Image
              src={current}
              alt={`${name} — photo ${active + 1} of ${images.length}`}
              fill
              priority
              sizes="(max-width: 1024px) 100vw, 700px"
              className="object-contain"
            />
          </button>
          <span className="product-gallery__counter absolute bottom-4 right-4 z-[2] rounded-full px-3 py-1.5 text-[11px] font-medium tabular-nums" aria-live="polite">
            {active + 1} / {images.length}
          </span>
          <span className="product-gallery__zoom absolute bottom-4 left-4 z-[2] rounded-full px-3 py-1.5 text-[10px] font-semibold uppercase tracking-[0.12em]">
            Tap to enlarge
          </span>
        </div>

        {images.length > 1 && (
          <ul className="product-gallery__thumbnails flex gap-2 overflow-x-auto pb-1 sm:w-[76px] sm:shrink-0 sm:flex-col sm:overflow-visible" aria-label="Product photos">
            {images.map((image, index) => (
              <li key={`${image}-${index}`} className="shrink-0">
                <button
                  type="button"
                  onClick={() => setActive(index)}
                  aria-label={`Show photo ${index + 1}`}
                  aria-pressed={index === active}
                  className={`product-gallery__thumbnail relative block aspect-square w-[68px] overflow-hidden rounded-[var(--radius-sm)] border-2 transition-colors sm:w-full ${
                    index === active ? 'is-active' : ''
                  }`}
                >
                  <Image src={image} alt="" fill sizes="76px" className="object-cover" />
                </button>
              </li>
            ))}
          </ul>
        )}
      </div>

      {lightboxOpen && (
        <div
          className="product-lightbox fixed inset-0 z-[100] grid place-items-center p-4 sm:p-8"
          role="dialog"
          aria-modal="true"
          aria-label={`Product photos for ${name}`}
          onMouseDown={(event) => {
            if (event.target === event.currentTarget) setLightboxOpen(false);
          }}
        >
          <button
            type="button"
            ref={closeButtonRef}\n            className="product-lightbox__close absolute right-4 top-4 z-10 grid size-11 place-items-center rounded-full text-2xl"
            onClick={() => setLightboxOpen(false)}
            aria-label="Close enlarged photo"
          >
            ×
          </button>
          {images.length > 1 && (
            <button type="button" onClick={previous} className="product-lightbox__nav absolute left-3 top-1/2 z-10 grid size-11 -translate-y-1/2 place-items-center rounded-full text-2xl sm:left-8" aria-label="Previous photo">‹</button>
          )}
          <div className="relative h-[82vh] w-full max-w-5xl">
            <Image src={current} alt={`${name} — photo ${active + 1} of ${images.length}`} fill sizes="100vw" className="object-contain" />
          </div>
          {images.length > 1 && (
            <button type="button" onClick={next} className="product-lightbox__nav absolute right-3 top-1/2 z-10 grid size-11 -translate-y-1/2 place-items-center rounded-full text-2xl sm:right-8" aria-label="Next photo">›</button>
          )}
          <p className="product-lightbox__count absolute bottom-4 rounded-full px-3 py-1.5 text-xs tabular-nums">{active + 1} / {images.length}</p>
        </div>
      )}
    </>
  );
}
