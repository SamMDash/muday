import Link from 'next/link';

type AdminSection = 'seller-approvals' | 'users' | 'analytics' | 'tools';

const sections: { id: AdminSection; label: string; href: string }[] = [
  { id: 'seller-approvals', label: 'Seller approvals', href: '/admin/seller-approvals' },
  { id: 'users', label: 'User management', href: '/admin/users' },
  { id: 'analytics', label: 'Analytics & reports', href: '/admin/analytics' },
  { id: 'tools', label: 'Admin tools', href: '/admin/tools' },
];

export function AdminNavigation({ active }: { active: AdminSection }) {
  return (
    <nav aria-label="Administration" className="mb-6 flex gap-2 overflow-x-auto border-b border-line pb-3">
      {sections.map((section) => {
        const selected = section.id === active;
        return (
          <Link
            key={section.id}
            href={section.href}
            aria-current={selected ? 'page' : undefined}
            className={`inline-flex h-10 shrink-0 items-center rounded-full px-4 text-sm font-semibold transition-colors ${selected ? 'bg-accent text-on-accent' : 'text-muted hover:bg-surface hover:text-ink'}`}
          >
            {section.label}
          </Link>
        );
      })}
    </nav>
  );
}
