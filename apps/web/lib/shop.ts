export const DELIVERY_ZONES = [
  { value: 'addis', label: 'Addis Ababa', fee: 150 },
  { value: 'regional', label: 'Other regions', fee: 250 },
] as const;

export type DeliveryZone = (typeof DELIVERY_ZONES)[number]['value'];

export const FREE_DELIVERY_THRESHOLD = 5000;

export function deliveryFee(subtotal: number, zone: DeliveryZone) {
  if (subtotal >= FREE_DELIVERY_THRESHOLD) return 0;
  return DELIVERY_ZONES.find((entry) => entry.value === zone)?.fee ?? 250;
}

export const PAYMENT_METHODS = [
  {
    value: 'cod',
    label: 'Cash on delivery',
    hint: 'Pay the courier when your order arrives.',
  },
  {
    value: 'bank_transfer',
    label: 'Bank transfer',
    hint: 'We send account details after you place the order.',
  },
  {
    value: 'card',
    label: 'Card',
    hint: 'Card checkout is available in the MUDAY mobile app.',
    disabled: true,
  },
] as const;

export const ORDER_STATUS_LABELS: Record<string, string> = {
  pending: 'Placed',
  processing: 'Preparing',
  shipped: 'On the way',
  delivered: 'Delivered',
  cancelled: 'Cancelled',
};
