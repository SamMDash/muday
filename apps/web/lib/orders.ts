export type OrderItemView = {
  id: string;
  name: string;
  qty: number;
  price: number;
  image: string | null;
  product: string | null;
};

export function parseOrderItems(value: unknown): OrderItemView[] {
  if (!Array.isArray(value)) return [];
  return value.flatMap((entry) => {
    if (!entry || typeof entry !== 'object') return [];
    const record = entry as Record<string, unknown>;
    const name = typeof record.name === 'string' ? record.name : null;
    if (!name) return [];
    const price = Number(record.price);
    const qty = Number(record.qty ?? record.quantity);
    return [
      {
        id: typeof record.id === 'string' ? record.id : name,
        name,
        qty: Number.isFinite(qty) && qty > 0 ? qty : 1,
        price: Number.isFinite(price) ? price : 0,
        image: typeof record.image === 'string' && record.image ? record.image : null,
        product: typeof record.product === 'string' && record.product ? record.product : null,
      },
    ];
  });
}

export const STATUS_STEPS = ['pending', 'processing', 'delivered'] as const;

export function statusIndex(status: string | null | undefined) {
  if (status === 'shipped') return 1; // Legacy status from the retired courier workflow.
  const index = STATUS_STEPS.indexOf((status ?? 'pending') as (typeof STATUS_STEPS)[number]);
  return index === -1 ? 0 : index;
}

export function statusTone(status: string | null | undefined) {
  switch (status) {
    case 'delivered':
      return 'bg-success-soft text-success';
    case 'cancelled':
      return 'bg-danger-soft text-danger';
    case 'shipped': // Legacy orders remain visible without a shipping workflow.
    case 'processing':
      return 'bg-accent-soft text-accent';
    default:
      return 'bg-surface-variant text-ink';
  }
}

export function formatDate(value: string | null | undefined) {
  if (!value) return '';
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return '';
  return new Intl.DateTimeFormat('en-GB', {
    day: 'numeric',
    month: 'short',
    year: 'numeric',
  }).format(date);
}

export function formatDateTime(value: string | null | undefined) {
  if (!value) return '';
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return '';
  return new Intl.DateTimeFormat('en-GB', {
    day: 'numeric',
    month: 'short',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  }).format(date);
}
