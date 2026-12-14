'use client';

import { useId, useRef, useState } from 'react';
import type { ChangeEvent } from 'react';

type SellerImageUploaderProps = {
  name: string;
  title: string;
  description: string;
  folder: string;
  preset: 'avatar' | 'product';
  maxFiles: number;
  maxFileSizeMb: number;
};

const ACCEPTED_TYPES = new Set(['image/jpeg', 'image/png', 'image/webp', 'image/avif']);

export function SellerImageUploader({
  name,
  title,
  description,
  folder,
  preset,
  maxFiles,
  maxFileSizeMb,
}: SellerImageUploaderProps) {
  const inputId = useId();
  const inputRef = useRef<HTMLInputElement>(null);
  const [urls, setUrls] = useState<string[]>([]);
  const [uploading, setUploading] = useState(false);
  const [progress, setProgress] = useState('');
  const [error, setError] = useState('');

  const cloudName = process.env.NEXT_PUBLIC_CLOUDINARY_CLOUD_NAME || 'djqujq4oj';
  const uploadPreset = preset === 'product'
    ? process.env.NEXT_PUBLIC_CLOUDINARY_UPLOAD_PRESET || 'zemen_products'
    : process.env.NEXT_PUBLIC_CLOUDINARY_AVATAR_PRESET || 'zemen_avatars';

  async function handleFiles(event: ChangeEvent<HTMLInputElement>) {
    const selected = Array.from(event.target.files ?? []);
    event.target.value = '';
    if (!selected.length) return;

    const remaining = maxFiles - urls.length;
    if (selected.length > remaining) {
      setError(`You can add ${remaining} more photo(s).`);
      return;
    }
    const invalid = selected.find((file) =>
      !ACCEPTED_TYPES.has(file.type) || file.size > maxFileSizeMb * 1024 * 1024,
    );
    if (invalid) {
      setError(`Use JPG, PNG, WebP or AVIF images no larger than ${maxFileSizeMb} MB each.`);
      return;
    }

    setError('');
    setUploading(true);
    const uploaded: string[] = [];
    try {
      for (let index = 0; index < selected.length; index++) {
        setProgress(`Uploading photo ${index + 1} of ${selected.length}…`);
        const payload = new FormData();
        payload.set('file', selected[index]);
        payload.set('upload_preset', uploadPreset);
        const publicIdPrefix = folder.replace(/[^a-z0-9]+/gi, '_').replace(/^_|_$/g, '');
        payload.set('public_id', `muday_${publicIdPrefix}_${crypto.randomUUID()}`);
        const response = await fetch(`https://api.cloudinary.com/v1_1/${cloudName}/image/upload`, {
          method: 'POST',
          body: payload,
        });
        const result = await response.json() as { secure_url?: string; error?: { message?: string } };
        if (!response.ok || !result.secure_url) {
          throw new Error(result.error?.message || 'Cloudinary could not upload this photo.');
        }
        uploaded.push(result.secure_url);
        setUrls((current) => maxFiles === 1 ? [result.secure_url!] : [...current, result.secure_url!]);
      }
    } catch (uploadError) {
      setError(uploadError instanceof Error ? uploadError.message : 'Photo upload failed. Please try again.');
    } finally {
      setUploading(false);
      setProgress('');
    }
  }

  function removeImage(url: string) {
    setUrls((current) => current.filter((item) => item !== url));
    setError('');
  }

  return (
    <div>
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <p className="text-sm font-medium text-ink">{title}</p>
          <p className="mt-1 text-xs leading-5 text-muted-2">{description}</p>
        </div>
        <span className="text-xs font-semibold text-muted">{urls.length}/{maxFiles} uploaded</span>
      </div>

      {urls.length > 0 && (
        <div className="mt-3 grid grid-cols-2 gap-3 sm:grid-cols-3">
          {urls.map((url) => (
            <div key={url} className="relative overflow-hidden rounded-xl border border-line bg-surface-variant">
              <img src={url} alt="Uploaded shop or product photo" className="aspect-[4/3] w-full object-cover" />
              <button type="button" onClick={() => removeImage(url)} disabled={uploading} aria-label="Remove uploaded photo" className="absolute right-2 top-2 rounded-full bg-black/70 px-2.5 py-1 text-xs font-semibold text-white hover:bg-black disabled:opacity-50">Remove</button>
            </div>
          ))}
        </div>
      )}

      {urls.map((url) => (
        <input key={url} type="hidden" name={name} value={url} />
      ))}
      {maxFiles === 1 && urls.length === 0 && <input type="hidden" name={name} value="" />}

      <input
        ref={inputRef}
        id={inputId}
        type="file"
        accept="image/jpeg,image/png,image/webp,image/avif"
        multiple={maxFiles > 1}
        disabled={uploading || urls.length >= maxFiles}
        onChange={handleFiles}
        className="sr-only"
      />
      <button
        type="button"
        onClick={() => inputRef.current?.click()}
        disabled={uploading || urls.length >= maxFiles}
        className="mt-3 inline-flex h-10 items-center rounded-full border border-line px-4 text-xs font-semibold text-heading transition-colors hover:border-accent hover:text-accent disabled:cursor-not-allowed disabled:opacity-50"
      >
        {uploading ? 'Uploading…' : urls.length ? 'Add another photo' : 'Choose photos'}
      </button>
      {uploading && <p role="status" aria-live="polite" className="mt-2 text-xs text-accent">{progress}</p>}
      {error && <p role="alert" className="mt-2 text-xs text-danger">{error}</p>}
    </div>
  );
}
