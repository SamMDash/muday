'use client';

import { useMemo, useState } from 'react';
import { updateSellerApplicationStatus } from './actions';

type SellerProfile = {
  id?: string;
  name?: string | null;
  display_name?: string | null;
  email?: string | null;
  phone_number?: string | null;
  photo_url?: string | null;
};

type SellerApplication = {
  id: string;
  shop_name?: string | null;
  business_name?: string | null;
  business_category?: string | null;
  business_address?: { city?: string | null; street?: string | null; region?: string | null; phone?: string | null; [key: string]: unknown } | null;
  business_type?: string | null;
  established_year?: number | string | null;
  business_description?: string | null;
  website?: string | null;
  specialties?: string[] | null;
  social_media?: Record<string, unknown> | null;
  business_images?: string[] | null;
  approval_status?: string | null;
  created_at?: string | null;
  updated_at?: string | null;
  profile?: SellerProfile | SellerProfile[] | null;
};

const filters = [
  { value: 'pending', label: 'Pending' },
  { value: 'approved', label: 'Approved' },
  { value: 'rejected', label: 'Rejected' },
  { value: 'all', label: 'All applications' },
] as const;

function profileOf(application: SellerApplication): SellerProfile {
  return Array.isArray(application.profile)
    ? application.profile[0] ?? {}
    : application.profile ?? {};
}

function statusOf(application: SellerApplication) {
  return (application.approval_status ?? 'pending').toLowerCase();
}

function formatDate(value?: string | null) {
  if (!value) return 'Date unavailable';
  const date = new Date(value);
  return Number.isNaN(date.getTime())
    ? 'Date unavailable'
    : new Intl.DateTimeFormat('en', { dateStyle: 'medium' }).format(date);
}

export function SellerApprovalsClient({
  applications,
  error,
  updated,
}: {
  applications: SellerApplication[];
  error?: string;
  updated?: string;
}) {
  const [filter, setFilter] = useState<(typeof filters)[number]['value']>('pending');
  const [search, setSearch] = useState('');
  const [expandedId, setExpandedId] = useState<string | null>(null);

  const counts = useMemo(() => ({
    pending: applications.filter((item) => statusOf(item) === 'pending').length,
    approved: applications.filter((item) => statusOf(item) === 'approved').length,
    rejected: applications.filter((item) => statusOf(item) === 'rejected').length,
  }), [applications]);

  const visibleApplications = useMemo(() => {
    const query = search.trim().toLowerCase();
    return applications.filter((application) => {
      const status = statusOf(application);
      const profile = profileOf(application);
      const matchesStatus = filter === 'all' || status === filter;
      const searchable = [
        profile.name,
        profile.display_name,
        profile.email,
        profile.phone_number,
        application.shop_name,
        application.business_name,
        application.business_category,
        application.business_address?.city,
      ].filter(Boolean).join(' ').toLowerCase();
      return matchesStatus && (!query || searchable.includes(query));
    });
  }, [applications, filter, search]);

  return (
    <div className="space-y-6">
      {error && <p role="alert" className="rounded-xl border border-danger/20 bg-danger-soft px-4 py-3 text-sm text-danger">{error}</p>}
      {updated && <p role="status" className="rounded-xl border border-success/20 bg-success-soft px-4 py-3 text-sm text-success">Seller application status updated: {updated}.</p>}

      <section className="grid grid-cols-3 gap-3">
        {[
          { label: 'Pending review', value: counts.pending, tone: 'text-warning', icon: '◷' },
          { label: 'Approved', value: counts.approved, tone: 'text-success', icon: '✓' },
          { label: 'Rejected', value: counts.rejected, tone: 'text-danger', icon: '×' },
        ].map((item) => (
          <div key={item.label} className="rounded-2xl border border-line bg-surface p-3.5 sm:p-5">
            <div className="flex items-center justify-between gap-2">
              <span className="text-[11px] font-semibold uppercase tracking-wide text-muted sm:text-xs">{item.label}</span>
              <span aria-hidden="true" className={`text-base font-bold ${item.tone}`}>{item.icon}</span>
            </div>
            <p className={`mt-2 font-display text-2xl font-semibold tabular-nums sm:text-3xl ${item.tone}`}>{item.value}</p>
          </div>
        ))}
      </section>

      <section className="rounded-2xl border border-line bg-surface p-4 sm:p-5">
        <div className="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
          <label className="relative block min-w-0 flex-1">
            <span className="sr-only">Search seller applications</span>
            <span aria-hidden="true" className="pointer-events-none absolute left-3.5 top-1/2 -translate-y-1/2 text-muted">⌕</span>
            <input
              value={search}
              onChange={(event) => setSearch(event.target.value)}
              placeholder="Search seller, shop, email, category or city"
              className="h-11 w-full rounded-xl border border-line bg-bg pl-10 pr-4 text-sm text-ink placeholder:text-muted-2 focus:border-accent focus:outline-none focus-visible:ring-2 focus-visible:ring-accent/20"
            />
          </label>
          <p className="text-xs text-muted">{visibleApplications.length} of {applications.length} applications</p>
        </div>
        <div className="mt-4 flex gap-2 overflow-x-auto pb-1">
          {filters.map((item) => {
            const selected = filter === item.value;
            const count = item.value === 'all' ? applications.length : counts[item.value];
            return (
              <button
                key={item.value}
                type="button"
                onClick={() => setFilter(item.value)}
                aria-pressed={selected}
                className={`inline-flex h-9 shrink-0 items-center gap-2 rounded-full border px-3.5 text-xs font-semibold transition-colors ${selected ? 'border-accent bg-accent-soft text-accent' : 'border-line bg-bg text-muted hover:border-accent/40 hover:text-ink'}`}
              >
                {item.label}<span className="tabular-nums opacity-75">{count}</span>
              </button>
            );
          })}
        </div>
      </section>

      {visibleApplications.length === 0 ? (
        <section className="rounded-2xl border border-dashed border-line bg-surface px-6 py-14 text-center">
          <div className="mx-auto flex size-12 items-center justify-center rounded-2xl bg-accent/10 text-xl text-accent" aria-hidden="true">⌕</div>
          <h2 className="mt-4 font-display text-xl font-semibold text-heading">{search || filter !== 'all' ? 'No matching applications' : 'No seller applications yet'}</h2>
          <p className="mx-auto mt-2 max-w-md text-sm leading-6 text-muted">{search || filter !== 'all' ? 'Try another search term or choose a different status filter.' : 'New self-registered seller applications will appear here for review.'}</p>
          {(search || filter !== 'pending') && <button type="button" onClick={() => { setSearch(''); setFilter('pending'); }} className="mt-4 text-sm font-semibold text-accent hover:underline">Clear filters</button>}
        </section>
      ) : (
        <section className="grid gap-4 xl:grid-cols-2">
          {visibleApplications.map((application) => {
            const profile = profileOf(application);
            const status = statusOf(application);
            const shopName = application.shop_name?.trim() || 'Unnamed shop';
            const businessName = application.business_name?.trim() || shopName;
            const applicant = profile.name?.trim() || profile.display_name?.trim() || 'Seller applicant';
            const city = application.business_address?.city?.trim();
            const statusTone = status === 'approved'
              ? 'bg-success-soft text-success'
              : status === 'rejected'
                ? 'bg-danger-soft text-danger'
                : 'bg-warning-soft text-warning';

            return (
              <article key={application.id} className="overflow-hidden rounded-2xl border border-line bg-surface shadow-[0_8px_26px_rgba(0,0,0,0.035)]">
                <div className="p-5 sm:p-6">
                  <div className="flex items-start gap-3">
                    <div className="flex size-11 shrink-0 items-center justify-center rounded-xl bg-accent/10 text-lg text-accent" aria-hidden="true">▦</div>
                    <div className="min-w-0 flex-1">
                      <div className="flex flex-wrap items-center gap-2">
                        <h2 className="font-display text-lg font-semibold text-heading">{shopName}</h2>
                        <span className={`rounded-full px-2.5 py-1 text-[10px] font-bold uppercase tracking-wide ${statusTone}`}>{status}</span>
                      </div>
                      <p className="mt-1 truncate text-sm text-muted">{businessName}</p>
                    </div>
                  </div>

                  <div className="mt-5 grid gap-3 sm:grid-cols-2">
                    <div className="min-w-0">
                      <p className="text-[10px] font-bold uppercase tracking-[0.14em] text-muted-2">Applicant</p>
                      <p className="mt-1 truncate text-sm font-semibold text-ink">{applicant}</p>
                      <p className="mt-0.5 truncate text-xs text-muted">{profile.email || 'No email provided'}</p>
                    </div>
                    <div className="min-w-0">
                      <p className="text-[10px] font-bold uppercase tracking-[0.14em] text-muted-2">Business</p>
                      <p className="mt-1 truncate text-sm font-semibold text-ink">{application.business_category || 'Uncategorised'}</p>
                      <p className="mt-0.5 truncate text-xs text-muted">{city || 'Location not provided'}</p>
                    </div>
                  </div>

                  {expandedId === application.id && (
                    <div className="mt-5 space-y-4 rounded-xl bg-bg p-4 sm:p-5">
                      <div>
                        <h3 className="text-xs font-bold uppercase tracking-[0.15em] text-accent">Applicant</h3>
                        <div className="mt-2 grid gap-2 text-sm sm:grid-cols-2">
                          <p><span className="text-muted">Name: </span>{applicant}</p>
                          <p><span className="text-muted">Email: </span>{profile.email || '—'}</p>
                          <p><span className="text-muted">Phone: </span>{profile.phone_number || application.business_address?.phone || '—'}</p>
                          <p><span className="text-muted">Submitted: </span>{formatDate(application.created_at)}</p>
                        </div>
                      </div>
                      <div className="border-t border-line pt-3">
                        <h3 className="text-xs font-bold uppercase tracking-[0.15em] text-accent">Business profile</h3>
                        <div className="mt-2 grid gap-2 text-sm sm:grid-cols-2">
                          <p><span className="text-muted">Category: </span>{application.business_category || '—'}</p>
                          <p><span className="text-muted">Business type: </span>{application.business_type || '—'}</p>
                          <p><span className="text-muted">Established: </span>{application.established_year || '—'}</p>
                          <p><span className="text-muted">Street: </span>{application.business_address?.street || '—'}</p>
                          <p><span className="text-muted">City: </span>{application.business_address?.city || '—'}</p>
                          <p><span className="text-muted">Region: </span>{application.business_address?.region || '—'}</p>
                          <p className="sm:col-span-2 break-all"><span className="text-muted">Website: </span>{application.website || '—'}</p>
                        </div>
                      </div>
                      {application.business_description && (
                        <div className="border-t border-line pt-3">
                          <h3 className="text-xs font-bold uppercase tracking-[0.15em] text-accent">Business description</h3>
                          <p className="mt-2 whitespace-pre-wrap text-sm leading-6 text-muted">{application.business_description}</p>
                        </div>
                      )}
                      {!!application.specialties?.length && (
                        <div className="border-t border-line pt-3">
                          <h3 className="text-xs font-bold uppercase tracking-[0.15em] text-accent">Specialties</h3>
                          <div className="mt-2 flex flex-wrap gap-2">{application.specialties.map((item) => <span key={item} className="rounded-full border border-line bg-surface px-3 py-1 text-xs font-medium text-ink">{item}</span>)}</div>
                        </div>
                      )}
                      {!!application.social_media && Object.values(application.social_media).some((value) => typeof value === 'string' && value.trim()) && (
                        <div className="border-t border-line pt-3">
                          <h3 className="text-xs font-bold uppercase tracking-[0.15em] text-accent">Social links</h3>
                          <div className="mt-2 grid gap-2 text-sm sm:grid-cols-2">{Object.entries(application.social_media).filter(([, value]) => typeof value === 'string' && value.trim()).map(([label, value]) => <p key={label} className="break-all"><span className="capitalize text-muted">{label}: </span>{String(value)}</p>)}</div>
                        </div>
                      )}
                      {!!application.business_images?.length && (
                        <div className="border-t border-line pt-3">
                          <h3 className="text-xs font-bold uppercase tracking-[0.15em] text-accent">Business images</h3>
                          <div className="mt-2 flex gap-3 overflow-x-auto pb-1">{application.business_images.filter(Boolean).map((url, index) => <img key={url + index} src={url} alt={`Business image ${index + 1}`} className="h-24 w-32 shrink-0 rounded-lg border border-line object-cover" loading="lazy" />)}</div>
                        </div>
                      )}
                    </div>
                  )}
                  <div className="mt-5 flex flex-wrap items-center justify-between gap-3 border-t border-line pt-4">
                    <p className="text-xs text-muted">Submitted {formatDate(application.created_at)}</p>
                    <div className="flex flex-wrap items-center gap-2">
                      <button type="button" onClick={() => setExpandedId(expandedId === application.id ? null : application.id)} aria-expanded={expandedId === application.id} className="inline-flex h-9 items-center rounded-full border border-line px-3.5 text-xs font-semibold text-ink transition-colors hover:border-accent/40 hover:text-accent">{expandedId === application.id ? 'Hide details' : 'Review details'}</button>
                      {status === 'pending' ? (
                        <>
                          <form action={updateSellerApplicationStatus} onSubmit={(event) => { if (!window.confirm(`Reject ${shopName}? This seller will not appear in the approved seller directory.`)) event.preventDefault(); }}>
                            <input type="hidden" name="sellerId" value={application.id} />
                            <input type="hidden" name="status" value="rejected" />
                            <button type="submit" className="inline-flex h-9 items-center rounded-full border border-line px-3.5 text-xs font-semibold text-muted transition-colors hover:border-danger/40 hover:text-danger">Reject</button>
                          </form>
                          <form action={updateSellerApplicationStatus} onSubmit={(event) => { if (!window.confirm(`Approve ${shopName}? The seller will become visible in the marketplace.`)) event.preventDefault(); }}>
                            <input type="hidden" name="sellerId" value={application.id} />
                            <input type="hidden" name="status" value="approved" />
                            <button type="submit" className="inline-flex h-9 items-center rounded-full bg-accent px-4 text-xs font-semibold text-on-accent transition-colors hover:bg-accent-hover">Approve seller</button>
                          </form>
                        </>
                      ) : (
                        <form action={updateSellerApplicationStatus} onSubmit={(event) => { if (!window.confirm(`Move ${shopName} back to pending review?`)) event.preventDefault(); }}>
                          <input type="hidden" name="sellerId" value={application.id} />
                          <input type="hidden" name="status" value="pending" />
                          <button type="submit" className="inline-flex h-9 items-center rounded-full border border-line px-3.5 text-xs font-semibold text-ink transition-colors hover:border-accent/40 hover:text-accent">Reopen review</button>
                        </form>
                      )}
                    </div>
                  </div>
                </div>
              </article>
            );
          })}
        </section>
      )}
    </div>
  );
}
