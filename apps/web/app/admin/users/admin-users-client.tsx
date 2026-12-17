'use client';

import { useMemo, useState } from 'react';
import { deleteAdminManagedUser, updateAdminManagedUserRole } from './actions';

type ProfileRecord = {
  id: string;
  name?: string | null;
  display_name?: string | null;
  email?: string | null;
  role?: string | null;
  photo_url?: string | null;
  phone_number?: string | null;
  registration_fee_paid?: boolean | string | number | null;
  seller_profile?: Record<string, unknown> | Record<string, unknown>[] | null;
  buyer_profile?: Record<string, unknown> | Record<string, unknown>[] | null;
};

type RoleFilter = 'all' | 'seller' | 'buyer';
type PaymentFilter = 'all' | 'paid' | 'unpaid';

function firstRecord(value: ProfileRecord['seller_profile'] | ProfileRecord['buyer_profile']) {
  return Array.isArray(value) ? value[0] ?? {} : value ?? {};
}

function asPaid(value: unknown) {
  return value === true || value === 1 || value === '1' || (typeof value === 'string' && value.toLowerCase() === 'true');
}

export function AdminUsersClient({
  users,
  currentUserId,
  error,
  updated,
}: {
  users: ProfileRecord[];
  currentUserId: string;
  error?: string;
  updated?: string;
}) {
  const [search, setSearch] = useState('');
  const [roleFilter, setRoleFilter] = useState<RoleFilter>('all');
  const [paymentFilter, setPaymentFilter] = useState<PaymentFilter>('all');

  const counts = useMemo(() => {
    const buyers = users.filter((user) => user.role === 'buyer');
    return {
      total: users.length,
      sellers: users.filter((user) => user.role === 'seller').length,
      buyers: buyers.length,
      paid: buyers.filter((user) => asPaid(firstRecord(user.buyer_profile).registration_fee_paid ?? user.registration_fee_paid)).length,
      unpaid: buyers.filter((user) => !asPaid(firstRecord(user.buyer_profile).registration_fee_paid ?? user.registration_fee_paid)).length,
    };
  }, [users]);

  const visibleUsers = useMemo(() => {
    const query = search.trim().toLowerCase();
    return users.filter((user) => {
      const seller = firstRecord(user.seller_profile);
      const buyer = firstRecord(user.buyer_profile);
      const role = (user.role ?? 'buyer').toLowerCase();
      const paid = asPaid(buyer.registration_fee_paid ?? user.registration_fee_paid);
      const matchesRole = roleFilter === 'all' || role === roleFilter;
      const matchesPayment = roleFilter !== 'buyer' || paymentFilter === 'all' ||
        (paymentFilter === 'paid' ? paid : !paid);
      const searchable = [
        user.name, user.display_name, user.email, user.phone_number, role,
        seller.business_name, seller.shop_name, seller.business_category,
      ].filter(Boolean).join(' ').toLowerCase();
      return matchesRole && matchesPayment && (!query || searchable.includes(query));
    });
  }, [users, search, roleFilter, paymentFilter]);

  return (
    <div className="space-y-6">
      {error && <p role="alert" className="rounded-xl border border-danger/20 bg-danger-soft px-4 py-3 text-sm text-danger">{error}</p>}
      {updated === 'role' && <p role="status" className="rounded-xl border border-success/20 bg-success-soft px-4 py-3 text-sm text-success">Account role updated successfully.</p>}
      {updated === 'deleted' && <p role="status" className="rounded-xl border border-success/20 bg-success-soft px-4 py-3 text-sm text-success">Account deleted successfully.</p>}

      <section className="grid grid-cols-2 gap-3 sm:grid-cols-3 xl:grid-cols-5">
        {[
          { label: 'Total users', value: counts.total, icon: '◎', tone: 'text-accent' },
          { label: 'Sellers', value: counts.sellers, icon: '▦', tone: 'text-woven-teal' },
          { label: 'Buyers', value: counts.buyers, icon: '◇', tone: 'text-woven-blue' },
          { label: 'Paid buyers', value: counts.paid, icon: '✓', tone: 'text-success' },
          { label: 'Unpaid buyers', value: counts.unpaid, icon: '◷', tone: 'text-warning' },
        ].map((item) => (
          <div key={item.label} className="rounded-2xl border border-line bg-surface p-4">
            <div className="flex items-center justify-between gap-2">
              <span className="text-[10px] font-bold uppercase tracking-[0.13em] text-muted sm:text-[11px]">{item.label}</span>
              <span aria-hidden="true" className={`text-base font-bold ${item.tone}`}>{item.icon}</span>
            </div>
            <p className={`mt-2 font-display text-2xl font-semibold tabular-nums sm:text-3xl ${item.tone}`}>{item.value}</p>
          </div>
        ))}
      </section>

      <section className="rounded-2xl border border-line bg-surface p-4 sm:p-5">
        <div className="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
          <label className="relative block min-w-0 flex-1">
            <span className="sr-only">Search users</span>
            <span aria-hidden="true" className="pointer-events-none absolute left-3.5 top-1/2 -translate-y-1/2 text-muted">⌕</span>
            <input value={search} onChange={(event) => setSearch(event.target.value)} placeholder="Search by name, email, phone or shop" className="h-11 w-full rounded-xl border border-line bg-bg pl-10 pr-4 text-sm text-ink placeholder:text-muted-2 focus:border-accent focus:outline-none focus-visible:ring-2 focus-visible:ring-accent/20" />
          </label>
          <p className="text-xs text-muted">{visibleUsers.length} of {users.length} accounts</p>
        </div>
        <div className="mt-4 flex flex-wrap gap-2">
          {([
            ['all', 'All accounts'],
            ['seller', 'Sellers'],
            ['buyer', 'Buyers'],
          ] as const).map(([value, label]) => (
            <button key={value} type="button" onClick={() => { setRoleFilter(value); if (value !== 'buyer') setPaymentFilter('all'); }} aria-pressed={roleFilter === value} className={`inline-flex h-9 items-center rounded-full border px-3.5 text-xs font-semibold transition-colors ${roleFilter === value ? 'border-accent bg-accent-soft text-accent' : 'border-line bg-bg text-muted hover:border-accent/40 hover:text-ink'}`}>{label}</button>
          ))}
        </div>
        {roleFilter === 'buyer' && (
          <div className="mt-3 flex flex-wrap items-center gap-2">
            <span className="mr-1 text-xs font-semibold text-muted">Registration payment</span>
            {([
              ['all', 'All'],
              ['paid', 'Paid'],
              ['unpaid', 'Not paid'],
            ] as const).map(([value, label]) => (
              <button key={value} type="button" onClick={() => setPaymentFilter(value)} aria-pressed={paymentFilter === value} className={`inline-flex h-8 items-center rounded-full border px-3 text-xs font-semibold transition-colors ${paymentFilter === value ? 'border-accent bg-accent-soft text-accent' : 'border-line bg-bg text-muted hover:border-accent/40 hover:text-ink'}`}>{label}</button>
            ))}
          </div>
        )}
      </section>

      {visibleUsers.length === 0 ? (
        <section className="rounded-2xl border border-dashed border-line bg-surface px-6 py-14 text-center">
          <div className="mx-auto flex size-12 items-center justify-center rounded-2xl bg-accent/10 text-xl text-accent" aria-hidden="true">⌕</div>
          <h2 className="mt-4 font-display text-xl font-semibold text-heading">No matching accounts</h2>
          <p className="mt-2 text-sm leading-6 text-muted">Try another search term or adjust the account filters.</p>
          <button type="button" onClick={() => { setSearch(''); setRoleFilter('all'); setPaymentFilter('all'); }} className="mt-4 text-sm font-semibold text-accent hover:underline">Clear filters</button>
        </section>
      ) : (
        <section className="grid gap-4 xl:grid-cols-2">
          {visibleUsers.map((user) => {
            const seller = firstRecord(user.seller_profile);
            const buyer = firstRecord(user.buyer_profile);
            const role = (user.role ?? 'buyer').toLowerCase();
            const paid = asPaid(buyer.registration_fee_paid ?? user.registration_fee_paid);
            const self = user.id === currentUserId;
            const displayName = user.name?.trim() || user.display_name?.trim() || user.email?.split('@')[0] || 'Unnamed account';
            const roleTone = role === 'admin' ? 'bg-danger-soft text-danger' : role === 'seller' ? 'bg-accent-soft text-accent' : 'bg-info-soft text-info';

            return (
              <article key={user.id} className="rounded-2xl border border-line bg-surface p-5 shadow-[0_8px_26px_rgba(0,0,0,0.035)] sm:p-6">
                <div className="flex items-start gap-3">
                  <div className="flex size-11 shrink-0 items-center justify-center overflow-hidden rounded-full border border-line bg-accent/10 text-sm font-bold text-accent">
                    {user.photo_url ? <img src={user.photo_url} alt="" className="size-full object-cover" /> : displayName.slice(0, 1).toUpperCase()}
                  </div>
                  <div className="min-w-0 flex-1">
                    <div className="flex flex-wrap items-center gap-2">
                      <h2 className="truncate font-display text-lg font-semibold text-heading">{displayName}</h2>
                      {self && <span className="rounded-full bg-accent/10 px-2 py-0.5 text-[10px] font-bold text-accent">Your account</span>}
                    </div>
                    <p className="mt-1 truncate text-sm text-muted">{user.email || 'No email provided'}</p>
                    {user.phone_number && <p className="mt-0.5 text-xs text-muted">{user.phone_number}</p>}
                  </div>
                  <span className={`rounded-full px-2.5 py-1 text-[10px] font-bold uppercase tracking-wide ${roleTone}`}>{role}</span>
                </div>

                <div className="mt-5 flex flex-wrap gap-2">
                  {role === 'buyer' ? (
                    <span className={`rounded-full px-3 py-1.5 text-xs font-semibold ${paid ? 'bg-success-soft text-success' : 'bg-warning-soft text-warning'}`}>Registration {paid ? 'paid' : 'unpaid'}</span>
                  ) : <span className="rounded-full bg-bg px-3 py-1.5 text-xs font-medium text-muted">Payment not applicable</span>}
                  {role === 'seller' && <span className="rounded-full bg-bg px-3 py-1.5 text-xs font-medium text-muted">{String(seller.business_name || seller.shop_name || 'Seller profile')}</span>}
                </div>

                <div className="mt-5 grid gap-3 border-t border-line pt-4 sm:grid-cols-[minmax(0,1fr)_auto] sm:items-end">
                  <form action={updateAdminManagedUserRole} onSubmit={(event) => { if (!window.confirm(`Change the role for ${displayName}? Promoting to seller activates the storefront; changing an existing seller to another role disables their public storefront.`)) event.preventDefault(); }} className="flex min-w-0 items-end gap-2">
                    <input type="hidden" name="userId" value={user.id} />
                    <label className="min-w-0 flex-1 text-[11px] font-semibold text-muted">
                      Account role
                      <select name="role" defaultValue={role} disabled={self} className="mt-1 h-10 w-full rounded-lg border border-line bg-bg px-3 text-xs font-semibold text-ink disabled:opacity-50">
                        <option value="buyer">Buyer</option>
                        <option value="seller">Seller</option>
                        <option value="admin">Administrator</option>
                      </select>
                    </label>
                    <button type="submit" disabled={self} className="h-10 shrink-0 rounded-full border border-line px-3.5 text-xs font-semibold text-ink transition-colors hover:border-accent/40 hover:text-accent disabled:cursor-not-allowed disabled:opacity-40">Save role</button>
                  </form>
                  <form action={deleteAdminManagedUser} onSubmit={(event) => { if (!window.confirm(`Permanently delete ${displayName}'s account? This action cannot be undone.`)) event.preventDefault(); }}>
                    <input type="hidden" name="userId" value={user.id} />
                    <button type="submit" disabled={self} className="h-10 w-full rounded-full border border-danger/30 px-4 text-xs font-semibold text-danger transition-colors hover:bg-danger-soft disabled:cursor-not-allowed disabled:opacity-40 sm:w-auto">Delete account</button>
                  </form>
                </div>
                {self && <p className="mt-3 text-[11px] leading-5 text-muted">Your own administrator account cannot be modified or deleted from this screen.</p>}
              </article>
            );
          })}
        </section>
      )}

      <p className="text-xs leading-5 text-muted">Registration payment status is displayed for review only. It cannot be manually changed here; membership activation must come from verified payment processing.</p>
    </div>
  );
}
