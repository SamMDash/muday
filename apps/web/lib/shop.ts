export const PAYMENT_METHODS = [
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
  shipped: 'Legacy shipment',
  delivered: 'Completed',
  cancelled: 'Cancelled',
};
