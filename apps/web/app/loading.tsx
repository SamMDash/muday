export default function Loading() {
  return (
    <main id="main" tabIndex={-1} className="container-page py-14" aria-busy="true" aria-live="polite">
      <span className="sr-only">Loading</span>
      <div className="h-5 w-40 animate-pulse rounded-full bg-surface-variant" />
      <div className="mt-4 h-10 w-72 max-w-full animate-pulse rounded-full bg-surface-variant" />
      <div className="mt-10 grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
        {[0, 1, 2, 3, 4, 5, 6, 7].map((i) => (
          <div key={i} className="space-y-3">
            <div className="aspect-[4/5] animate-pulse rounded-[var(--radius)] bg-surface-variant" />
            <div className="h-3 w-2/3 animate-pulse rounded-full bg-surface-variant" />
            <div className="h-3 w-1/3 animate-pulse rounded-full bg-surface-variant" />
          </div>
        ))}
      </div>
    </main>
  );
}
