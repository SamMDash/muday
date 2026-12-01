export function SectionHeading({
  eyebrow,
  title,
  action,
}: {
  eyebrow?: string;
  title: string;
  action?: React.ReactNode;
}) {
  return (
    <div className="mb-8 flex flex-wrap items-end justify-between gap-4">
      <div>
        {eyebrow && (
          <p className="mb-2 text-[11px] font-semibold uppercase tracking-[0.18em] text-accent">
            {eyebrow}
          </p>
        )}
        <h2 className="font-display text-[26px] leading-tight tracking-tight text-heading sm:text-[32px]">
          {title}
        </h2>
        {/* the loom: a hairline thread rule under every section title */}
        <div className="mt-3 h-px w-16 bg-gradient-to-r from-accent to-transparent" />
      </div>
      {action}
    </div>
  );
}
