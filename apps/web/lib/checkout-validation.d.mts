export type CheckoutLine = {
  id: string;
  quantity: number;
};

export function normalizeCheckoutLines(value: unknown): CheckoutLine[];
export function isUuid(value: unknown): value is string;
