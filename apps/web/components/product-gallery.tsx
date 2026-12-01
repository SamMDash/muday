'use client';

import Image from 'next/image';
import { useState } from 'react';

export function ProductGallery({
  images,
  name,
}: {
  images: string[];
  name: string;
}) {
  const [active, setActive] = useState(0);
  const current = images[active];

  if (images.length === 0) {
    return (
      <div className="grid aspect-[4/5] place-items-center rounded-[var(--radius-lg)] bg-surface-variant text-sm text-muted-2">
        Photos coming soon
      </div>
    );
  }

  return (
    <div className="flex flex-col gap-3 sm:flex-row-reverse sm:gap-4">
      <div className="relative aspect-[4/5] flex-1 overflow-hidden rounded-[var(--radius-lg)] bg-surface-variant">
        <Image
          src={current}
          alt={`${name} — photo ${active + 1} of ${images.length}`}
          fill
          priority
          sizes="(max-width: 1024px) 100vw, 620px"
          className="object-cover"
        />
      </div>

      {images.length > 1 && (
        <ul className="flex gap-2 sm:w-20 sm:flex-col" aria-label="Product photos">
          {images.map((image, index) => (
            <li key={image}>
              <button
                type="button"
                onClick={() => setActive(index)}
                aria-label={`Show photo ${index + 1}`}
                aria-current={index === active}
                className={`relative block aspect-square w-16 overflow-hidden rounded-[var(--radius-sm)] border-2 transition-colors sm:w-full ${
                  index === active ? 'border-accent' : 'border-transparent hover:border-line'
                }`}
              >
                <Image src={image} alt="" fill sizes="80px" className="object-cover" />
              </button>
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}
